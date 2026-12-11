// Read-only: lists the vendor PTP opcodes a WPD device reported in its DeviceInfo.
using System;
using System.Runtime.InteropServices;

[StructLayout(LayoutKind.Sequential)]
struct PROPERTYKEY { public Guid fmtid; public uint pid; public PROPERTYKEY(Guid g, uint p) { fmtid = g; pid = p; } }

[StructLayout(LayoutKind.Explicit, Size = 24)]
struct PROPVARIANT { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public uint ulVal; }

[ComImport, Guid("6848f6f2-3155-4f86-b6f5-263eeeab3143"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IPortableDeviceValues {
    void GetCount(out uint c);
    void GetAt(uint i, ref PROPERTYKEY k, IntPtr v);
    void SetValue(ref PROPERTYKEY k, IntPtr v);
    void GetValue(ref PROPERTYKEY k, IntPtr v);
    void SetStringValue(ref PROPERTYKEY k, [MarshalAs(UnmanagedType.LPWStr)] string v);
    void GetStringValue(ref PROPERTYKEY k, [MarshalAs(UnmanagedType.LPWStr)] out string v);
    void SetUnsignedIntegerValue(ref PROPERTYKEY k, uint v);
    void GetUnsignedIntegerValue(ref PROPERTYKEY k, out uint v);
    void SetSignedIntegerValue(ref PROPERTYKEY k, int v);
    void GetSignedIntegerValue(ref PROPERTYKEY k, out int v);
    void SetUnsignedLargeIntegerValue(ref PROPERTYKEY k, ulong v);
    void GetUnsignedLargeIntegerValue(ref PROPERTYKEY k, out ulong v);
    void SetSignedLargeIntegerValue(ref PROPERTYKEY k, long v);
    void GetSignedLargeIntegerValue(ref PROPERTYKEY k, out long v);
    void SetFloatValue(ref PROPERTYKEY k, float v);
    void GetFloatValue(ref PROPERTYKEY k, out float v);
    void SetErrorValue(ref PROPERTYKEY k, int v);
    void GetErrorValue(ref PROPERTYKEY k, out int v);
    void SetKeyValue(ref PROPERTYKEY k, ref PROPERTYKEY v);
    void GetKeyValue(ref PROPERTYKEY k, out PROPERTYKEY v);
    void SetBoolValue(ref PROPERTYKEY k, int v);
    void GetBoolValue(ref PROPERTYKEY k, out int v);
    void SetIUnknownValue(ref PROPERTYKEY k, [MarshalAs(UnmanagedType.IUnknown)] object v);
    void GetIUnknownValue(ref PROPERTYKEY k, [MarshalAs(UnmanagedType.IUnknown)] out object v);
    void SetGuidValue(ref PROPERTYKEY k, ref Guid v);
    void GetGuidValue(ref PROPERTYKEY k, out Guid v);
    void SetBufferValue(ref PROPERTYKEY k, IntPtr v, uint n);
    void GetBufferValue(ref PROPERTYKEY k, out IntPtr v, out uint n);
    void SetIPortableDeviceValuesValue(ref PROPERTYKEY k, IPortableDeviceValues v);
    void GetIPortableDeviceValuesValue(ref PROPERTYKEY k, out IPortableDeviceValues v);
    void SetIPortableDevicePropVariantCollectionValue(ref PROPERTYKEY k, IPortableDevicePropVariantCollection v);
    void GetIPortableDevicePropVariantCollectionValue(ref PROPERTYKEY k, out IPortableDevicePropVariantCollection v);
}

[ComImport, Guid("89b2e422-4f1b-4316-bcef-a44afea83eb3"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IPortableDevicePropVariantCollection {
    void GetCount(ref uint c);
    void GetAt(uint i, ref PROPVARIANT v);
    void Add(ref PROPVARIANT v);
}

[ComImport, Guid("625e2df8-6392-4cf0-9ad1-3cfa5f17775c"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IPortableDevice {
    void Open([MarshalAs(UnmanagedType.LPWStr)] string id, IPortableDeviceValues clientInfo);
    void SendCommand(uint flags, IPortableDeviceValues p, out IPortableDeviceValues r);
    void Content(out IntPtr c);
    void Capabilities(out IntPtr c);
    void Cancel();
    void Close();
}


// Fixed, read-only probe of the OM-3 factory USB channel (MTP mode). No other request can be sent.
static class P {
    static readonly Guid COMMON = new Guid("F0422A9C-5DC8-4440-B5BD-5DF28835658A");
    static readonly Guid MTPEXT = new Guid("4D545058-1A2E-4106-A357-771E0819FC56");
    const uint CMD_NO_DATA = 12, CMD_READ = 13, CMD_READ_DATA = 15, CMD_END = 17;
    const uint CMD_WRITE = 14, CMD_WRITE_DATA = 16;
    const uint OP_ADJ_SESSION = 0x9034, OP_MODEL_DATA_IN = 0x902a, OP_MODEL_DATA_OUT = 0x902b;
    const uint SESSION_OPEN = 1, SESSION_CLOSE = 2, SKIP_TAKE_INIT = 0xa55a, SUB_GET_USB_INFO = 0x34;
    const uint SUB_SHELL_CMD = 0x0f, SUB_SHELL_OUTPUT = 0x2f, SHELL_CAPTURE_AND_RUN = 0x3, SHELL_READ_AND_FREE = 0;
    // The only shell commands this probe can send: read-only.
    static readonly System.Collections.Generic.Dictionary<string, string> SHELL_TESTS = new System.Collections.Generic.Dictionary<string, string> {
        { "help", "help" },
        { "mdump", "mdump4 60021020 10" },
    };
    const uint READ_LIMIT = 16385;
    static byte[] lastRead;
    static IPortableDevice dev;

    static IPortableDeviceValues NewValues() {
        return (IPortableDeviceValues)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("0c15d503-d017-47ce-9016-7b3f978721cc")));
    }
    static PROPERTYKEY K(Guid g, uint p) { return new PROPERTYKEY(g, p); }

    static IPortableDeviceValues Send(uint cmdId, Action<IPortableDeviceValues> fill) {
        var v = NewValues();
        var cat = K(COMMON, 1001); var id = K(COMMON, 1002); var g = MTPEXT;
        v.SetGuidValue(ref cat, ref g); v.SetUnsignedIntegerValue(ref id, cmdId);
        fill(v);
        IPortableDeviceValues r; dev.SendCommand(0, v, out r);
        var hrk = K(COMMON, 1003); int hr; r.GetErrorValue(ref hrk, out hr);
        if (hr != 0) throw new Exception(string.Format("WPD command {0} failed, HRESULT 0x{1:x8}", cmdId, hr));
        return r;
    }
    static void SetOp(IPortableDeviceValues v, uint op, uint[] ps) {
        var opk = K(MTPEXT, 1001); v.SetUnsignedIntegerValue(ref opk, op);
        var col = (IPortableDevicePropVariantCollection)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("08a99e2f-6d6d-4b80-af5a-baf2bcbe4cb9")));
        foreach (var p in ps) { var pv = new PROPVARIANT(); pv.vt = 19; pv.ulVal = p; col.Add(ref pv); }
        var pk = K(MTPEXT, 1002); v.SetIPortableDevicePropVariantCollectionValue(ref pk, col);
    }
    static uint Response(IPortableDeviceValues r) {
        var k = K(MTPEXT, 1003); uint c; r.GetUnsignedIntegerValue(ref k, out c); return c;
    }
    static uint NoData(uint op, params uint[] ps) {
        Console.Write("send 0x{0:x4} ({1}) ... ", op, string.Join(", ", Array.ConvertAll(ps, x => "0x" + x.ToString("x"))));
        uint c = Response(Send(CMD_NO_DATA, v => SetOp(v, op, ps)));
        Console.WriteLine("response 0x{0:x4}", c); return c;
    }
    static uint Read(uint op, params uint[] ps) {
        Console.Write("send 0x{0:x4} ({1}) with data to read ... ", op, string.Join(", ", Array.ConvertAll(ps, x => "0x" + x.ToString("x"))));
        var r = Send(CMD_READ, v => SetOp(v, op, ps));
        var ck = K(MTPEXT, 1006); string ctx; r.GetStringValue(ref ck, out ctx);
        var sk = K(MTPEXT, 1007); ulong size; r.GetUnsignedLargeIntegerValue(ref sk, out size);
        Console.WriteLine("{0} bytes offered", size);
        uint n = (uint)Math.Min(size, READ_LIMIT);
        if (n > 0) {
            IntPtr buf = Marshal.AllocCoTaskMem((int)n);
            var rr = Send(CMD_READ_DATA, v => {
                v.SetStringValue(ref ck, ctx);
                var nk = K(MTPEXT, 1008); v.SetUnsignedIntegerValue(ref nk, n);
                var dk = K(MTPEXT, 1012); v.SetBufferValue(ref dk, buf, n);
            });
            var dk2 = K(MTPEXT, 1012); IntPtr outp; uint got; rr.GetBufferValue(ref dk2, out outp, out got);
            var bytes = new byte[got]; Marshal.Copy(outp, bytes, 0, (int)got); Marshal.FreeCoTaskMem(outp); Marshal.FreeCoTaskMem(buf);
            lastRead = bytes;
            if (got <= 64) Console.WriteLine("  data: {0}", BitConverter.ToString(bytes));
        }
        uint c = Response(Send(CMD_END, v => v.SetStringValue(ref ck, ctx)));
        Console.WriteLine("  response 0x{0:x4}", c); return c;
    }

    static uint Write(uint op, byte[] data, params uint[] ps) {
        Console.Write("send 0x{0:x4} ({1}) with {2} data bytes ... ", op, string.Join(", ", Array.ConvertAll(ps, x => "0x" + x.ToString("x"))), data.Length);
        var r = Send(CMD_WRITE, v => { SetOp(v, op, ps); var sk = K(MTPEXT, 1007); v.SetUnsignedLargeIntegerValue(ref sk, (ulong)data.Length); });
        var ck = K(MTPEXT, 1006); string ctx; r.GetStringValue(ref ck, out ctx);
        IntPtr buf = Marshal.AllocCoTaskMem(data.Length); Marshal.Copy(data, 0, buf, data.Length);
        var wr = Send(CMD_WRITE_DATA, v => {
            v.SetStringValue(ref ck, ctx);
            var nk = K(MTPEXT, 1010); v.SetUnsignedIntegerValue(ref nk, (uint)data.Length);
            var dk = K(MTPEXT, 1012); v.SetBufferValue(ref dk, buf, (uint)data.Length);
        });
        Marshal.FreeCoTaskMem(buf);
        var wk = K(MTPEXT, 1011); uint written; wr.GetUnsignedIntegerValue(ref wk, out written);
        Console.WriteLine("{0} written", written);
        uint c = Response(Send(CMD_END, v => v.SetStringValue(ref ck, ctx)));
        Console.WriteLine("  response 0x{0:x4}", c); return c;
    }

    static int Main(string[] a) {
        if (a.Length < 2 || (a[1] != "usbinfo" && !SHELL_TESTS.ContainsKey(a[1]))) { Console.WriteLine("usage: AdjProbe DEVICE_PATH usbinfo|help|mdump [--send]"); return 2; }
        bool help = a[1] != "usbinfo";
        string shellCmd = help ? SHELL_TESTS[a[1]] : null;
        Console.WriteLine(help
            ? "plan: 0x9034(1, 0xa55a) open, 0x902b(0x0f, 0x3) shell \"" + shellCmd + "\", 0x902a(0x2f, 0) read output, 0x9034(2) close"
            : "plan: 0x9034(1, 0xa55a) open, 0x902a(0x34) USB info, 0x9034(2) close");
        if (a.Length < 3 || a[2] != "--send") { Console.WriteLine("dry run: nothing sent (add --send)"); return 0; }
        dev = (IPortableDevice)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("728a21c5-3d9e-48d7-9810-864848f0f404")));
        dev.Open(a[0], NewValues());
        bool opened = false;
        try {
            opened = NoData(OP_ADJ_SESSION, SESSION_OPEN, SKIP_TAKE_INIT) == 0x2001;
            if (opened && !help) Read(OP_MODEL_DATA_IN, SUB_GET_USB_INFO);
            if (opened && help && Write(OP_MODEL_DATA_OUT, System.Text.Encoding.ASCII.GetBytes(shellCmd), SUB_SHELL_CMD, SHELL_CAPTURE_AND_RUN) == 0x2001) {
                Read(OP_MODEL_DATA_IN, SUB_SHELL_OUTPUT, SHELL_READ_AND_FREE);
                if (lastRead != null) { System.IO.File.WriteAllBytes("shell-output.txt", lastRead); Console.WriteLine("output saved to shell-output.txt"); }
            }
            else Console.WriteLine("session not opened: stopping");
        } catch (Exception e) { Console.WriteLine("error: " + e.Message); }
        finally {
            if (opened) { try { NoData(OP_ADJ_SESSION, SESSION_CLOSE); } catch (Exception e) { Console.WriteLine("close error: " + e.Message); } }
            dev.Close();
        }
        return 0;
    }
}
