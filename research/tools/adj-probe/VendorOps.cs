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

static class P {
    static readonly Guid COMMON = new Guid("F0422A9C-5DC8-4440-B5BD-5DF28835658A");
    static readonly Guid MTPEXT = new Guid("4D545058-1A2E-4106-A357-771E0819FC56");

    static int Main(string[] a) {
        var dev = (IPortableDevice)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("728a21c5-3d9e-48d7-9810-864848f0f404")));
        var info = (IPortableDeviceValues)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("0c15d503-d017-47ce-9016-7b3f978721cc")));
        dev.Open(a[0], info);
        var cmd = (IPortableDeviceValues)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("0c15d503-d017-47ce-9016-7b3f978721cc")));
        var cat = new PROPERTYKEY(COMMON, 1001); var id = new PROPERTYKEY(COMMON, 1002);
        var g = MTPEXT; cmd.SetGuidValue(ref cat, ref g); cmd.SetUnsignedIntegerValue(ref id, 11);
        IPortableDeviceValues res; dev.SendCommand(0, cmd, out res);
        var hrk = new PROPERTYKEY(COMMON, 1003); int hr; res.GetErrorValue(ref hrk, out hr);
        if (hr != 0) { Console.WriteLine("command HRESULT 0x{0:x8}", hr); dev.Close(); return 1; }
        var opk = new PROPERTYKEY(MTPEXT, 1005); IPortableDevicePropVariantCollection ops;
        res.GetIPortableDevicePropVariantCollectionValue(ref opk, out ops);
        uint n = 0; ops.GetCount(ref n);
        Console.WriteLine("{0} vendor opcodes:", n);
        for (uint i = 0; i < n; i++) { var v = new PROPVARIANT(); ops.GetAt(i, ref v); Console.Write("0x{0:x4} ", v.ulVal); }
        Console.WriteLine();
        dev.Close();
        return 0;
    }
}
