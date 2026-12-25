"""Developer tool: compile src/VisualBridge.c and write patches.json.

patches.json holds only positions, new bytes and code written for this project. It never holds bytes read from a
Microsoft file. The RTM files are opened only to check sizes and section layout.
usage: python -I make_patches.py <RTM Windows folder> <cl.exe> <work folder>
"""
import hashlib, json, os, struct, subprocess, sys
win, cl, work = sys.argv[1:4]
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(here)
APP = 'SystemApps/Microsoft.MicrosoftEdge_8wekyb3d8bbwe/'

def pe(path):
    d = open(os.path.join(win, path), 'rb').read(); p = struct.unpack_from('<I', d, 60)[0]
    n = struct.unpack_from('<H', d, p + 6)[0]; o = p + 24 + struct.unpack_from('<H', d, p + 20)[0]
    secs = [struct.unpack_from('<4I', d, o + 40 * i + 8) for i in range(n)]
    image = struct.unpack_from('<I', d, p + 80)[0]
    return d, secs, image, struct.unpack_from('<2I', d, p + 24 + 112 + 24)

def compile_bridge(source, wanted, *defines):
    """-> {name: (code, [(begin, end, unwind bytes)])}; every relocation that is not unwind data is an error."""
    obj = os.path.join(work, source + '.obj')
    subprocess.run([cl, '-nologo', '-c', '-O1', '-GS-', '-Zl', *defines, '-Fo' + obj, os.path.join(root, 'src', source + '.c')], check=True)
    d = open(obj, 'rb').read(); n, = struct.unpack_from('<H', d, 2); symoff, nsym = struct.unpack_from('<2I', d, 8)
    sec = []
    for i in range(n):
        o = 20 + 40 * i; size, raw, rel = struct.unpack_from('<3I', d, o + 16); nrel, = struct.unpack_from('<H', d, o + 32)
        sec.append((d[o:o + 8].rstrip(b'\0'), d[raw:raw + size] if raw else b'', [struct.unpack_from('<IIH', d, rel + 10 * j) for j in range(nrel)]))
    strings = symoff + 18 * nsym
    def sym(i):
        o = symoff + 18 * i; v, s = struct.unpack_from('<Ih', d, o + 8)
        name = d[strings + struct.unpack_from('<I', d, o + 4)[0]:].split(b'\0')[0] if d[o:o + 4] == bytes(4) else d[o:o + 8].rstrip(b'\0')
        return name.decode(), v, s
    out = {}
    i = 0
    while i < nsym:
        name, v, s = sym(i)
        if name in wanted: out[name] = [s, v, []]
        i += 1 + d[symoff + 18 * i + 17]
    for nm, body, rel in sec:
        if nm != b'.pdata': continue
        rel = {r[0]: r[1] for r in rel}
        for o in range(0, len(body), 12):
            b, e, u = struct.unpack_from('<3I', body, o)
            _, bv, bs = sym(rel[o]); _, uv, us = sym(rel[o + 8]); _, ev, es = sym(rel[o + 4])
            x = sec[us - 1]; at = uv + u; flags, cnt = x[1][at] >> 3, x[1][at + 2]
            if flags: raise SystemExit('chained unwind data or handler: not supported')
            for f in out.values():
                if f[0] == bs: f[2].append((bv + b - f[1], ev + e - f[1], x[1][at:at + 4 + 2 * (cnt + cnt % 2)]))
    res = {}
    for name, (s, v, un) in out.items():
        if sec[s - 1][2]: raise SystemExit('relocation inside ' + name)
        res[name] = (sec[s - 1][1][v:], un)
        if not un: raise SystemExit('no unwind data for ' + name)
    return res

r32 = lambda frm, to: struct.pack('<i', to - (frm + 4))
def call(at, to): return b'\xe8' + r32(at + 1, to)
def jmp(at, to): return b'\xe9' + r32(at + 1, to)

def lea_rdx(at, to): return b'\x48\x8d\x15' + r32(at + 3, to)
# Task Manager in current Windows closes itself when a window belongs to a process file named MicrosoftEdgeCP.exe. The page
# process therefore runs from a copy with another name of the same length. The strings the 2015 code compares stay as they are.
PAGE = 'edgerevivedpage.exe'; PAGEW = (PAGE + '\0').encode('utf-16le')

def finish(path, name, edits, code=None, funcs=(), data=0):
    d, secs, image, exc = pe(path)
    e = {'file': path.replace('/', '\\'), 'sha256': hashlib.sha256(d).hexdigest().upper(), 'edits': [{'rva': '0x%x' % r, 'bytes': b.hex(), 'why': w} for r, b, w in edits]}
    if code is not None:
        code = bytearray(code); table = []
        for b, en, u in funcs:
            while len(code) % 4: code.append(0)
            table.append([image + b, image + en, image + len(code)]); code += u
        e['codeSection'] = {'name': '.edgerv', 'rva': '0x%x' % image, 'bytes': code.hex(), 'functions': [['0x%x' % v for v in t] for t in table]}
        if data:   # the patcher places the copied exception table after the code; the data section follows on the next page
            size = (len(code) + 15 & ~15) + exc[1] + 12 * len(table)
            if image + (size + 0xfff & ~0xfff) != DATA: raise SystemExit('data section must be at 0x%x' % (image + (size + 0xfff & ~0xfff)))
            e['dataSection'] = {'name': '.edgerw', 'rva': '0x%x' % DATA, 'size': data}
    return name, e

br = compile_bridge('VisualBridge', ('bridge_add', 'bridge_remove'))
KEYS, LOOP, TEXT, STATE = 0x700, 0xb00, 0xd40, 0x800   # key_notify, page_get_message and their names in the code section; their state in the data section
WORDS = 'imm32.dll\0'.encode('utf-16le') + 'msctf.dll\0'.encode('utf-16le') + b'TF_Notify\0TF_GetThreadMgr\0'
def whole(c, at, target):
    """Replaces the one 'mov reg, marker' in c by 'lea reg, [target]'."""
    mark = struct.pack('<Q', 0x1122334455667788); i = c.index(mark) - 2
    if c.count(mark) != 1 or c[i] & 0xfe != 0x48 or c[i + 1] & 0xf8 != 0xb8: raise SystemExit('unexpected code')
    return c[:i] + bytes([0x4c if c[i] & 1 else 0x48, 0x8d, 5 | (c[i + 1] & 7) << 3]) + r32(at + i + 3, target) + b'\x0f\x1f\x00' + c[i + 10:]
MAGIC = b'\x48\xb8' + struct.pack('<Q', 0x1122334455667788)
IMG = pe(APP + 'eModel.dll')[2]
exc = pe(APP + 'eModel.dll')[3]
def emodel_code(DATA):
    code = bytearray(b'\xcc' * 0x690) + PAGEW; fn = []
    code = code.ljust(TEXT, b'\xcc') + WORDS
    keys = compile_bridge('KeyBridge', ('key_notify', 'page_get_message'), '-DSTATE=0x%x' % (DATA + STATE), '-DTEXT=0x%x' % (IMG + TEXT), '-DNOTIFY=0x%x' % (IMG + KEYS))
    for name, at, room in (('key_notify', KEYS, LOOP - KEYS), ('page_get_message', LOOP, TEXT - LOOP)):
        c, un = keys[name]
        if name == 'key_notify': c = c[:max(e for _, e, _ in un)]
        if len(c) > room: raise SystemExit('%s is too long: 0x%x' % (name, len(c)))
        code[at:at + len(c)] = whole(c, IMG + at, 0); fn += [(at + b, at + e, u) for b, e, u in un]
    for name, at in (('bridge_add', 0), ('bridge_remove', 0x400)):
        c, un = br[name]
        if c.count(MAGIC) != 1 or len(c) > (0x400 if at == 0 else 0x200): raise SystemExit('unexpected code for ' + name)
        i = c.index(MAGIC); c = c[:i] + b'\x48\x8d\x05' + r32(IMG + at + i + 3, DATA) + b'\x0f\x1f\x00' + c[i + 10:]   # lea rax,[state]; nop
        code[at:at + len(c)] = c; fn += [(at + b, at + e, u) for b, e, u in un]
    t = 0x600; b = b'\x48\x83\xec\x28'                                              # sub rsp,28h
    b += b'\x48\x8d\x05' + r32(IMG + t + len(b) + 3, 0x65738)                        # lea rax,[eModel's per-thread legacy device getter]
    b += b'\x48\x89\x05' + r32(IMG + t + len(b) + 3, DATA)                           # mov [state],rax
    b += call(IMG + t + len(b), IMG) + b'\x8b\xf8\xb3\x01\x48\x83\xc4\x28\xc3'       # call bridge_add; mov edi,eax; mov bl,1; add rsp,28h; ret
    code[t:t + len(b)] = b; fn.append((t, t + len(b), bytes.fromhex('0104010004420000')))
    t = 0x640; b = b'\x48\x8b\xd3\x48\x8b\xce'; b += jmp(IMG + t + len(b), IMG + 0x400); code[t:t + len(b)] = b      # rdx=rbx, rcx=rsi
    t = 0x660; b = b'\x48\x8b\x55\x50\x48\x8b\xce'; b += jmp(IMG + t + len(b), IMG + 0x400); code[t:t + len(b)] = b  # rdx=[rbp+50h], rcx=rsi
    t = 0x670; b = b'\x83\xfa\x21\x74\x06\xff\x25'; b += r32(IMG + t + len(b), 0x2ec298) + b'\xb8\x03\0\0\0\xc3'; code[t:t + len(b)] = b   # WM_MOUSEACTIVATE: MA_NOACTIVATE, else jmp DefWindowProcW
    return code, sorted(fn)   # the exception table is searched by address
code, fn = emodel_code(IMG + 0x1000)
size = len(code) + sum(len(u) + 4 for *_, u in fn); DATA = IMG + ((size + 15 & ~15) + exc[1] + 12 * len(fn) + 0xfff & ~0xfff)
code, fn = emodel_code(DATA)
nop = lambda n: b'\x90' * n
files = dict([
 finish(APP + 'eModel.dll', 'eModel.dll', [
  (0x67d10, call(0x67d10, IMG + 0x600) + nop(1), 'show content visuals through a shared visual'),
  (0xe5624, call(0xe5624, IMG + 0x640) + nop(3), 'matching removal'),
  (0xe5652, call(0xe5652, IMG + 0x660) + nop(4), 'matching removal of the previous visual'),
  (0x3256a, call(0x3256a, IMG + 0x670) + nop(1), 'a click in the page must not ask for activation: Windows refuses it and drops the button press'),
  (0x1049e2, lea_rdx(0x1049e2, IMG + 0x690), 'look for the page process under its new file name'),
  (0x6f642, call(0x6f642, IMG + LOOP) + nop(1), 'the page loop takes keys back from the input service, see src/KeyBridge.c'),
  (0x24eca6, call(0x24eca6, IMG + LOOP) + nop(1), 'same, the other message loop'),
  (0xaa4d4, nop(6), 'a refused DetachInputQueues must not end the browser'),
  (0xaa570, nop(6), 'a refused ReattachInputQueues must not end the browser')], code, fn, 0x1000),
 finish(APP + 'MicrosoftEdge.exe', 'MicrosoftEdge.exe', [
  (0x8e68e, b'\x40', 'CloseRequest: add_CloseRequested is slot 8 now'),
  (0x124f77, b'\x40', 'same, developer tools page')]),
 finish(APP + 'F12AppFrame2.dll', 'F12AppFrame2.dll', [   # and host-read edits, see src/Patch.ps1
  # cmp edx,21h; je +6; jmp [DefWindowProcW]; push 3; pop rax; ret. It replaces a bare jump that is already a registered call target (CFG).
  (0x19bf0, b'\x83\xfa\x21\x74\x06\xff\x25' + r32(0x19bf7, 0x31500) + b'\x6a\x03\x58\xc3', 'a click in the developer tools must not ask for activation, as in eModel.dll'),
  (0x190d5, b'\x48\x8d\x05' + r32(0x190d8, 0x19bf0), 'the developer tools window uses it for messages it does not handle')]),
])
def supported_attrs():
    """The text store's RequestSupportedAttrs from the point where its arguments are loaded: rdx = identifiers, r10 = count, r8 = this.
    The 2015 code recorded an identifier without a value, so the value of an earlier answer remained. Current Windows releases it."""
    AT, END, KNOWN = 0xb80c97, 0xb80cf9, 0x12da1b0; b = bytearray(); at = {}; fix = []
    def o(h): b.extend(bytes.fromhex(h))
    def j(op, to): b.extend((op, 0)); fix.append((len(b) - 1, to))
    at['next'] = 0; o('0f1002 4c8d0d'); b.extend(r32(AT + len(b), KNOWN)); o('b904000000')     # xmm0 = identifier; r9 = known identifiers; ecx = 4
    at['try'] = len(b); o('488b02 493b01'); j(0x75, 'other'); o('488b4208 493b4108'); j(0x74, 'found')
    at['other'] = len(b); o('4983c110 ffc9'); j(0x75, 'try'); j(0xeb, 'done')
    at['found'] = len(b); o('418b809c010000 41ff809c010000 488d4c4003 48c1e104 4c01c1 0f1101 4883611800 4883612000')   # entry = this + 48 * (n++ + 1); store identifier, empty value
    at['done'] = len(b); o('4883c210 49ffca'); j(0x75, 'next')
    for p, to in fix: b[p] = at[to] - p - 1 & 255
    if len(b) > END - AT: raise SystemExit('supported_attrs is too long')
    return AT, bytes(b).ljust(END - AT, b'\x90'), 'a click in a text field must not end the page: give attributes an empty value'
files.update([finish('System32/edgehtml.dll', 'edgehtml.dll', [supported_attrs()])])
IMG2 = pe('System32/iertutil.dll')[2]
# sub rsp,38h; lea rax,[rbp-48h]; mov [rsp+20h],rax; xor r8d,r8d; xor r9d,r9d; mov rcx,rdi; call rbx; add rsp,38h; ret
launch = bytes.fromhex('4883ec38488d45b848894424204533c04533c9488bcfffd34883c438c3')
def own_name(at):
    """Runs once when the DLL starts, before other code asks for the program name. In the renamed page process it puts the
    name the 2015 code and wininet expect back into the loader's own record. Other processes still see the real file name."""
    a = bytes.fromhex('65488b042560000000' '488b4018' '488b4010' '6683785826' '75')   # rax = first loader entry (the program); its name is 19 characters?
    b = bytes.fromhex('488b4860'); s = at + len(a) + 1 + len(b)                        # rcx = name buffer
    b += lea_rdx(s, at + 0x80) + bytes.fromhex('4533c0')
    top = len(b); b += bytes.fromhex('420fb70401' '83c820' '66423b0402' '75'); hole = len(b); b += b'\0' + bytes.fromhex('4983c002' '4983f826')   # compare, ignoring case
    b += b'\x75' + struct.pack('b', top - len(b) - 2)
    b += lea_rdx(at + len(a) + 1 + len(b), 0xab798)                                    # iertutil's own copy of the old name
    top = len(b); b += bytes.fromhex('4983e802' '420fb70402' '6642890401'); b += b'\x75' + struct.pack('b', top - len(b) - 2)
    b = bytearray(b); b[hole] = len(b) - hole - 1
    c = a + bytes([len(b)]) + bytes(b); c += jmp(at + len(c), 0x4dec4)                 # go on to __security_init_cookie
    if len(c) > 0x80: raise SystemExit('own_name is too long')
    return c.ljust(0x80, b'\xcc') + PAGEW
files.update([
 finish('System32/iertutil.dll', 'iertutil.dll', [
  (0x2aaa, b'\x48', 'RestrictedAppContainer factory: Open is slot 9 now (8 is a delete)'),
  (0x2942, call(0x2942, IMG2) + nop(4), 'RestrictedAppContainer launch takes two more arguments now'),
  (0x1435, b'\x4c\x8d\x05' + r32(0x1438, IMG2 + 0xa0), 'start the page process from the renamed copy'),
  # Experimental .107: weakens the page sandbox. Same container for browser and pages, so that Windows lets a page have the keyboard.
  (0x30f36, jmp(0x30f36, 0x610c2), 'start pages in the container of the browser'),
  (0x4d60c, call(0x4d60c, IMG2 + 0x20), 'restore the name inside the page process')], launch.ljust(0x20, b'\xcc') + own_name(IMG2 + 0x20), [(0, len(launch), bytes.fromhex('0104010004620000'))]),
 finish('System32/browserbroker.dll', 'browserbroker.dll', [
  # xor edx,edx; lea rax,[rsp+40h]; [rax-8],[rax-10h],[rax-18h]=0; [rax-20h]=rax; [rax]=0FEh; rcx=[rax+8]; lea r9,[rax+20h]; xor r8d,r8d
  (0x3af6, bytes.fromhex('33d2488d442440488950f8488950f0488950e8488940e048c700fe000000488b48084c8d48204533c0') + nop(5), 'RtlQueryPackageClaims has an eighth argument now; pass null')]),
])
json.dump({'comment': 'Positions and new bytes only. Applied on the user\'s PC to files taken from their own Windows 10 build 10240 ISO.', 'files': files},
          open(os.path.join(root, 'patches.json'), 'w', newline='\n'), indent=1)
print('ok', {k: v['sha256'][:8] for k, v in files.items()}, 'data 0x%x' % DATA)
