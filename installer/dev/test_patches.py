"""Loads the patched DLLs without running their start-up code and calls the added code with stand-in objects."""
import ctypes as C, json, os, struct, sys
work, win = sys.argv[1:3]; P = C.c_void_p; Q = C.c_uint64; I = C.c_int
k = C.WinDLL('kernel32', use_last_error=True); nt = C.WinDLL('ntdll')
k.LoadLibraryExW.restype = P; k.LoadLibraryExW.argtypes = [C.c_wchar_p, P, C.c_uint]
k.VirtualAlloc.restype = P; k.VirtualAlloc.argtypes = [P, C.c_size_t, C.c_uint, C.c_uint]
nt.RtlLookupFunctionEntry.restype = P; nt.RtlLookupFunctionEntry.argtypes = [Q, P, P]
bad = []
def ck(name, ok, info=''):
    print('ok  ' if ok else 'FAIL', name, info, flush=True)
    if not ok: bad.append(name)
def load(n):
    h = k.LoadLibraryExW(os.path.join(work, n), None, 1); ck('load ' + n, bool(h), '' if h else C.get_last_error()); return h
mem = k.VirtualAlloc(None, 0x1000, 0x3000, 0x40)
def tramp(target, rbx=0, rdi=0, rsi=0, rbp=0, want='rax'):
    """Code that sets the registers the browser has at the call site and calls target; keeps the caller's registers."""
    c = b'\x53\x57\x56\x55\x48\x83\xec\x28'
    for op, v in ((b'\x48\xbb', rbx), (b'\x48\xbf', rdi), (b'\x48\xbe', rsi), (b'\x48\xbd', rbp), (b'\x48\xb8', target)): c += op + struct.pack('<Q', v)
    c += b'\xff\xd0' + {'rax': b'', 'edi': b'\x8b\xc7', 'bl': b'\x0f\xb6\xc3'}[want] + b'\x48\x83\xc4\x28\x5d\x5e\x5f\x5b\xc3'
    C.memmove(mem, c, len(c)); return mem
seen = []; alive = []
def obj(slots):
    """Stand-in COM object: slots = {index: (argument types, python function)}."""
    vt = (Q * 40)(); o = (Q * 64)()
    for i, (args, f) in slots.items():
        cb = C.WINFUNCTYPE(I, *args)(f); alive.append(cb); vt[i] = C.cast(cb, P).value
    o[40] = C.addressof(vt); alive.extend((vt, o)); return C.addressof(o) + 320
F = C.WINFUNCTYPE(C.c_uint, Q, Q, Q, Q)
PAGE = 'edgerevivedpage.exe'
spec = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'patches.json')))['files']
DATA = int(spec['eModel.dll']['dataSection']['rva'], 16)
e = load('eModel.dll')
if e:
    IMG = 0x554000; code = e + IMG
    par = obj({16: ((P, P, I, P), lambda a, b, c, d: seen.append(('add', a, b, c, d)) or 0), 17: ((P, P), lambda a, b: seen.append(('rem', a, b)) or 0)})
    r = F(tramp(code + 0x600, want='edi'))(par, 0x1111, 1, 0)
    ck('AddVisual passes through, result in edi', r == 0 and seen[-1:] == [('add', par, 0x1111, 1, None)], seen[-1:])
    ck('bl = 1', F(tramp(code + 0x600, want='bl'))(par, 0x1111, 1, 0) == 1)
    ck('device getter address stored', Q.from_address(e + DATA).value == e + 0x65738)
    F(tramp(code + 0x640, rbx=0x2222, rsi=par))(0, 0, 0, 0); ck('RemoveVisual', seen[-1] == ('rem', par, 0x2222))
    fr = (Q * 32)(); fr[10] = 0x3333
    F(tramp(code + 0x660, rsi=par, rbp=C.addressof(fr)))(0, 0, 0, 0); ck('RemoveVisual (previous)', seen[-1] == ('rem', par, 0x3333))
    # A refused visual must go on to the bridge: here its first step (QueryInterface on the device) fails with E_FAIL.
    asked = []
    par2 = obj({0: ((P, P, P), lambda a, b, c: asked.append(C.string_at(b, 16)) or -2147467259), 16: ((P, P, I, P), lambda a, b, c, d: -2147467262)})
    r = F(tramp(code + 0x600, want='edi'))(par2, 0x1111, 1, 0)
    ck('refused visual takes the bridge path', len(asked) == 1 and asked[0][:4] == bytes.fromhex('45adb4bc'), '%08X' % r)
    f = P(); dw = C.windll.user32.DefWindowProcW; C.windll.user32.GetDesktopWindow.restype = P; desk = C.windll.user32.GetDesktopWindow()
    old = C.c_uint(); k.VirtualProtect.argtypes = [P, C.c_size_t, C.c_uint, P]; k.VirtualProtect(e + 0x2ec298, 8, 4, C.byref(old)); Q.from_address(e + 0x2ec298).value = C.cast(dw, P).value
    w = C.WINFUNCTYPE(C.c_ssize_t, P, C.c_uint, Q, Q)(code + 0x670); d = C.WINFUNCTYPE(C.c_ssize_t, P, C.c_uint, Q, Q)(C.cast(dw, P).value)
    ck('page click: no activation', w(desk, 0x21, 0, 0) == 3); ck('other messages reach DefWindowProc', [w(desk, x, 0, 0) for x in (0x84, 0x20, 0x0e)] == [d(desk, x, 0, 0) for x in (0x84, 0x20, 0x0e)])
    b = C.string_at(e + 0x1049e2, 7); ck('page process lookup uses the new name', b[:3] == b'\x48\x8d\x15' and C.wstring_at(e + 0x1049e9 + struct.unpack('<i', b[3:])[0]) == PAGE)
    for rva, tgt in ((0x3256a, 0x670), (0x67d10, 0x600), (0xe5624, 0x640), (0xe5652, 0x660), (0x6f642, 0xb00), (0x24eca6, 0xb00)):
        b = C.string_at(e + rva, 5); ck('call site 0x%x' % rva, b[0] == 0xe8 and rva + 5 + struct.unpack('<i', b[1:])[0] == IMG + tgt)
    # Keyboard: a stand-in import table, input method and Windows key handler.
    imp = {0x2eb5d8: 'GetModuleHandleW', 0x2eb490: 'GetProcAddress', 0x2eb338: 'VirtualProtect'}; fnk = lambda n: C.cast(getattr(k, n), P).value
    k.VirtualProtect(e + 0x2eb000, 0x2000, 4, C.byref(old))
    for a, n in imp.items(): Q.from_address(e + a).value = fnk(n)
    msgs = []; gm = C.WINFUNCTYPE(I, P, P, C.c_uint, C.c_uint)(lambda *a: msgs.append(a) or 1); Q.from_address(e + 0x2ebf80).value = C.cast(gm, P).value
    held = set(); ks = C.WINFUNCTYPE(C.c_short, I)(lambda v: -128 if v in held else 0); Q.from_address(e + 0x2ec208).value = C.cast(ks, P).value
    k.GetModuleHandleW.restype = P; k.GetProcAddress.restype = P; k.GetProcAddress.argtypes = [P, C.c_char_p]
    C.WinDLL('msctf'); im = k.GetModuleHandleW('imm32.dll'); real = k.GetProcAddress(k.GetModuleHandleW('msctf.dll'), b'TF_Notify')
    size = C.c_uint.from_address(im + C.c_uint.from_address(im + 60).value + 80).value
    r = C.WINFUNCTYPE(I, P, P, C.c_uint, C.c_uint)(code + 0xb00)(0x11, 0x22, 3, 4)
    st = e + DATA + 0x800; slots = [a for a in range(im, im + size - 7, 8) if Q.from_address(a).value == code + 0x700]
    ck('message loop call passes through', r == 1 and msgs == [(0x11, 0x22, 3, 4)], msgs)
    ck('key hook is in place, once', C.c_int.from_address(st + 16).value == 1 and len(slots) == 1 and Q.from_address(st).value == real, [hex(a - im) for a in slots])
    if slots: k.VirtualProtect(slots[0], 8, 4, C.byref(old)); Q.from_address(slots[0]).value = real; k.VirtualProtect(slots[0], 8, old.value, C.byref(old))
    win_keys = []; wn = C.WINFUNCTYPE(I, C.c_uint, Q, P)(lambda c, v, p: win_keys.append(v) or 3); ime = {'open': 0, 'comp': 0, 'doc': 1}; ref = [0]
    A = ((P,), lambda a: ref.__setitem__(0, ref[0] - 1) or 1)
    def give(o):
        def f(p): ref[0] += 1; Q.from_address(p).value = o(); return 0
        return f
    def val(a, p): C.memmove(p, struct.pack('<HHHHq', 3, 0, 0, 0, ime['open']), 16); return 0
    def nxt(a, n, p, g):
        C.c_uint.from_address(g).value = ime['comp']
        if ime['comp']: ref[0] += 1; Q.from_address(p).value = view
        return 0 if ime['comp'] else 1
    view = obj({2: A}); enum = obj({2: A, 4: ((P, C.c_uint, P, P), nxt)}); comp = obj({2: A, 4: ((P, P), lambda a, p: give(lambda: enum)(p))})
    ctx = obj({2: A, 0: ((P, P, P), lambda a, g, p: give(lambda: comp)(p))}); doc = obj({2: A, 6: ((P, P), lambda a, p: give(lambda: ctx)(p))})
    cpt = obj({2: A, 4: ((P, P), val)}); cm = obj({2: A, 3: ((P, P, P), lambda a, g, p: give(lambda: cpt)(p))})
    def focus(a, p):
        if ime['doc']: return give(lambda: doc)(p)
        Q.from_address(p).value = 0; return 1
    tm = obj({2: A, 0: ((P, P, P), lambda a, g, p: give(lambda: cm)(p)), 7: ((P, P), focus)}); gt = C.WINFUNCTYPE(I, P)(lambda p: give(lambda: tm)(p))
    Q.from_address(st).value = C.cast(wn, P).value; Q.from_address(st + 8).value = C.cast(gt, P).value
    hook = C.WINFUNCTYPE(I, C.c_uint, Q, P)(code + 0x700); info = (Q * 8)()
    def to_windows(keys, what=2, **s):
        ime.update({'open': 0, 'comp': 0, 'doc': 1}); ime.update(s); del win_keys[:]
        res = [hook(what << 16, v, C.addressof(info)) for v in keys]
        if [x == 3 for x in res] != [v in win_keys for v in keys]: return 'result mismatch'
        return win_keys[:]
    plain = [0x41, 0x20, 0x30, 0xbc, 8, 9, 13, 0x1b, 0x22, 0x25, 0x7b, 0x10, 0x11]
    ck('input method off: all keys go to the page', to_windows(plain) == [])
    ck('switch keys go to Windows', to_windows([0x19, 0xf3, 0xf4, 0x1c, 0xe7]) == [0x19, 0xf3, 0xf4, 0x1c, 0xe7])
    ck('input method on: only characters go to Windows', to_windows(plain, open=1) == [0x41, 0x20, 0x30, 0xbc])
    held.add(0x11); ck('input method on: Ctrl shortcuts go to the page', to_windows([0x41, 0x43], open=1) == []); held.clear()
    ck('while composing: all keys go to Windows', to_windows(plain, open=1, comp=1) == plain)
    ck('outside a text field: all keys go to the page', to_windows(plain, open=1, doc=0) == [])
    ck('other notifications go to Windows', to_windows([0x41], what=7) == [0x41] and to_windows([0x41], what=3) == [0x41])
    ck('every reference is released', ref[0] == 0, ref[0])
i = load('iertutil.dll')
if i:
    got = []; f = C.WINFUNCTYPE(C.c_uint, P, P, P, P, P)(lambda *a: got.append(a) or 0x1234); fr = (Q * 32)(); bp = C.addressof(fr) + 128
    # r8 and r9 hold junk; the added code must clear them. rdx is the command line.
    r = F(tramp(i + 0x376000, rbx=C.cast(f, P).value, rdi=0x4444, rbp=bp))(9, 0x5555, 9, 9)
    ck('RAC launch arguments', r == 0x1234 and got == [(0x4444, 0x5555, None, None, bp - 0x48)], got)
if i:
    b = C.string_at(i + 0x1435, 7); ck('page process is started under the new name', b[:3] == b'\x4c\x8d\x05' and C.wstring_at(i + 0x143c + struct.unpack('<i', b[3:])[0]) == PAGE)
    b = C.string_at(i + 0x30f36, 5); ck('pages start in the browser container (reduced isolation)', b[0] == 0xe9 and 0x30f3b + struct.unpack('<i', b[1:])[0] == 0x610c2)
    b = C.string_at(i + 0x4d60c, 5); ck('start-up call goes to the added code', b[0] == 0xe8 and 0x4d611 + struct.unpack('<i', b[1:])[0] == 0x376020)
    # The added code edits the loader's record of this program, so give that record a stand-in name for the test. The cookie set-up it goes on to is a plain return here.
    old = C.c_uint(); k.VirtualProtect.argtypes = [P, C.c_size_t, C.c_uint, P]; k.VirtualProtect(i + 0x4dec4, 1, 0x40, C.byref(old)); C.memmove(i + 0x4dec4, b'\xc3', 1)
    nt.RtlGetCurrentPeb.restype = Q; q = lambda a: Q.from_address(a).value
    ent = q(q(nt.RtlGetCurrentPeb() + 0x18) + 0x10); keep = C.string_at(ent + 0x58, 16)
    def rename(name):
        s = C.create_unicode_buffer(name + '#', 64); C.memmove(ent + 0x58, struct.pack('<HHIQ', 2 * len(name), 2 * len(name) + 2, 0, C.addressof(s)), 16)
        try: C.WINFUNCTYPE(None)(i + 0x376020)()
        finally: C.memmove(ent + 0x58, keep, 16)
        return s.value
    ck('page process gets its old name back', [rename(x) for x in (PAGE, 'EdgeRevivedPage.exe')] == ['microsoftedgecp.exe#'] * 2)
    same = ['python.exe', 'MicrosoftEdge.exe', 'browser_broker.exe', 'edgerevivedpagf.exe', 'xdgerevivedpage.exe', 'edgerevivedpage.exe2']
    ck('other programs keep their names', [rename(x) for x in same] == [x + '#' for x in same])
h = load('edgehtml.dll')
if h:
    known = [C.string_at(h + 0x12da1b0 + 16 * j, 16) for j in range(4)]; store = (C.c_ubyte * 0x400)(*([0xAA] * 0x400)); C.c_uint.from_address(C.addressof(store) + 0x19c).value = 1
    want = C.create_string_buffer(known[3] + b'x' * 16 + known[0], 48)
    r = C.WINFUNCTYPE(I, P, C.c_uint, C.c_uint, P)(h + 0xb80c60)(C.addressof(store), 0, 3, C.addressof(want)); m = bytes(store)
    ck('text attributes get an empty value', r == 0 and m[0x19c:0x1a0] == struct.pack('<I', 3) and m[96:112] == known[3] and m[144:160] == known[0] and m[120:136] == bytes(16) and m[168:184] == bytes(16))
    ck('nothing else is written', m[:96] == b'\xaa' * 96 and m[112:120] + m[136:144] + m[160:168] + m[184:0x19c] + m[0x1a0:] == b'\xaa' * (8 + 8 + 8 + 0x19c - 184 + 0x400 - 0x1a0))
t = load('F12AppFrame2.dll')
if t:
    dw = C.windll.user32.DefWindowProcW; C.windll.user32.GetDesktopWindow.restype = P; desk = C.windll.user32.GetDesktopWindow()
    old = C.c_uint(); k.VirtualProtect.argtypes = [P, C.c_size_t, C.c_uint, P]; k.VirtualProtect(t + 0x31500, 8, 4, C.byref(old)); Q.from_address(t + 0x31500).value = C.cast(dw, P).value
    T = C.WINFUNCTYPE(C.c_ssize_t, P, C.c_uint, Q, Q); w = T(t + 0x19bf0); d = T(C.cast(dw, P).value)
    ck('developer tools click: no activation', w(desk, 0x21, 0, 0) == 3); ck('developer tools: other messages reach DefWindowProc', [w(desk, x, 0, 0) for x in (0x84, 0x20, 0x0e)] == [d(desk, x, 0, 0) for x in (0x84, 0x20, 0x0e)])
    b = C.string_at(t + 0x190d5, 7); ck('developer tools window uses that code', b[:3] == b'\x48\x8d\x05' and 0x190dc + struct.unpack('<i', b[3:])[0] == 0x19bf0)
    a = open(os.path.join(win, 'SystemApps/Microsoft.MicrosoftEdge_8wekyb3d8bbwe/F12AppFrame2.dll'), 'rb').read()
    ck('only padding was used', a[0x18ff7:0x19000] == b'\xcc' * 9)
    cfg = t + struct.unpack('<I', C.string_at(t + struct.unpack('<I', C.string_at(t + 60, 4))[0] + 24 + 112 + 80, 4))[0]
    tab, n, fl = struct.unpack('<QQI', C.string_at(cfg + 0x80, 20)); st = 4 + (fl >> 28)
    ck('that code is a registered call target', 0x19bf0 in [struct.unpack('<I', C.string_at(tab + st * j, 4))[0] for j in range(n)])
def unwind(name, h, rvas):
    for r in rvas:
        b = Q(); p = nt.RtlLookupFunctionEntry(h + r, C.byref(b), None)
        ck('%s unwind data covers 0x%x' % (name, r), bool(p) and b.value == h and C.c_uint.from_address(p).value <= r < C.c_uint.from_address(p + 4).value)
if e: unwind('eModel', e, (0x554005, 0x554200, 0x554410, 0x554610, 0x554780, 0x554b20, 0x67d10, 0xaa4c6))
if i: unwind('iertutil', i, (0x376006, 0x2949))
for n, s in spec.items():
    a = open(os.path.join(win, s['file']), 'rb').read(); b = open(os.path.join(work, n), 'rb').read()
    d = sum(x != y for x, y in zip(a[0x400:], b[0x400:])); lim = sum(len(x['bytes']) // 2 for x in s['edits']) + (16 if n == 'MicrosoftEdge.exe' else 6)
    ck(n + ' changed bytes in the original part', 0 < d <= lim, '%d of at most %d; %d bytes appended' % (d, lim, len(b) - len(a)))
import uuid
host = open(os.path.join(os.environ['WINDIR'], 'System32', 'twinapi.appcore.dll'), 'rb').read()
old, now = (uuid.UUID(x).bytes_le for x in ('a3aa412f-d204-4295-b7c9-42792a159251', '6e470d39-e79f-453c-92ef-6310edefd440'))
x = open(os.path.join(work, 'MicrosoftEdge.exe'), 'rb').read(); want = now if now in host else old
ck('title bar identifier is the one this Windows knows', x.count(want) == 1 and x[0x321e58:0x321e68] == want and want in host)
x = open(os.path.join(work, 'F12AppFrame2.dll'), 'rb').read(); ck('no old dcomp ordinal left in F12AppFrame2', struct.pack('<Q', 1 << 63 | 1017) not in x)
print('FAILED: %d' % len(bad)); sys.exit(bool(bad))
