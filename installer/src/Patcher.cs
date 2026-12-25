// Applies patches.json to a file taken from the user's own ISO. The input must match the expected SHA-256 exactly.
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;

namespace EdgeRevived {
    public sealed class Edit { public uint Rva; public byte[] Bytes; }

    public static class Patcher {
        static ushort U16(byte[] d, int o) { return BitConverter.ToUInt16(d, o); }
        static uint U32(byte[] d, int o) { return BitConverter.ToUInt32(d, o); }
        static void Put(byte[] d, int o, uint v) { BitConverter.GetBytes(v).CopyTo(d, o); }
        static uint Up(uint v, uint a) { return (v + a - 1) / a * a; }

        public static byte[] Hex(string s) {
            var r = new byte[s.Length / 2];
            for (int i = 0; i < r.Length; i++) r[i] = Convert.ToByte(s.Substring(2 * i, 2), 16);
            return r;
        }
        public static string Sha256(byte[] d) { using (var h = SHA256.Create()) return BitConverter.ToString(h.ComputeHash(d)).Replace("-", ""); }

        static int Offset(byte[] d, int table, int count, uint rva, int length) {
            for (int i = 0; i < count; i++) {
                int o = table + 40 * i; uint va = U32(d, o + 12), size = U32(d, o + 16), raw = U32(d, o + 20);
                if (rva >= va && rva + length <= va + size) return (int)(raw + rva - va);
            }
            throw new InvalidDataException("Address outside the file: 0x" + rva.ToString("x"));
        }
        static void Header(byte[] d, int o, string name, uint vsize, uint rva, uint rawSize, uint raw, uint flags) {
            for (int i = 0; i < 40; i++) if (d[o + i] != 0) throw new InvalidDataException("No room for another section header.");
            for (int i = 0; i < name.Length; i++) d[o + i] = (byte)name[i];
            Put(d, o + 8, vsize); Put(d, o + 12, rva); Put(d, o + 16, rawSize); Put(d, o + 20, raw); Put(d, o + 36, flags);
        }

        // code == null: edits only. functions: triples (begin, end, unwind info) for the exception table.
        public static byte[] Apply(byte[] input, string sha256, Edit[] edits, string codeName, uint codeRva, byte[] code, uint[] functions, string dataName, uint dataRva, uint dataSize) {
            if (Sha256(input) != sha256) throw new InvalidDataException("This is not the expected Windows 10 build 10240 (x64) file.");
            var d = (byte[])input.Clone();
            int pe = (int)U32(d, 60), count = U16(d, pe + 6), table = pe + 24 + U16(d, pe + 20), dirs = pe + 24 + 112;
            foreach (var e in edits) e.Bytes.CopyTo(d, Offset(d, table, count, e.Rva, e.Bytes.Length));
            Put(d, dirs + 32, 0); Put(d, dirs + 36, 0);   // the original signature no longer applies
            if (code != null) {
                uint align = U32(d, pe + 24 + 32), fileAlign = U32(d, pe + 24 + 36), headers = U32(d, pe + 24 + 60);
                if (U32(d, pe + 24 + 56) != codeRva) throw new InvalidDataException("Unexpected image size.");
                if (table + 40 * (count + (dataSize > 0 ? 2 : 1)) > headers) throw new InvalidDataException("No room for section headers.");
                uint excRva = U32(d, dirs + 24), excSize = U32(d, dirs + 28);
                int excAt = Offset(d, table, count, excRva, (int)excSize);
                var body = new List<byte>(code);
                while (body.Count % 16 != 0) body.Add(0);
                uint newExc = codeRva + (uint)body.Count;
                for (int i = 0; i < excSize; i++) body.Add(d[excAt + i]);
                foreach (var f in functions) body.AddRange(BitConverter.GetBytes(f));
                uint vsize = (uint)body.Count, end = codeRva + Up(vsize, align);
                while (body.Count % fileAlign != 0) body.Add(0);
                uint raw = Up((uint)d.Length, fileAlign);
                Header(d, table + 40 * count, codeName, vsize, codeRva, (uint)body.Count, raw, 0x60000020); count++;
                if (dataSize > 0) {
                    if (dataRva != end) throw new InvalidDataException("Unexpected data address.");
                    Header(d, table + 40 * count, dataName, dataSize, dataRva, 0, 0, 0xC0000080); count++;
                    end = dataRva + Up(dataSize, align);
                }
                BitConverter.GetBytes((ushort)count).CopyTo(d, pe + 6);
                Put(d, pe + 24 + 56, end); Put(d, dirs + 24, newExc); Put(d, dirs + 28, excSize + 4 * (uint)functions.Length);
                var all = new byte[raw + body.Count];
                d.CopyTo(all, 0); body.CopyTo(all, (int)raw); d = all;
            }
            Put(d, pe + 24 + 64, 0);
            Put(d, pe + 24 + 64, CheckSum(d));
            return d;
        }
        static uint CheckSum(byte[] d) {
            ulong s = 0;
            for (int i = 0; i < d.Length; i += 2) { s += (uint)(d[i] | (i + 1 < d.Length ? d[i + 1] << 8 : 0)); s = (s & 0xffff) + (s >> 16); }
            s = (s & 0xffff) + (s >> 16);
            return (uint)s + (uint)d.Length;
        }
    }
}
