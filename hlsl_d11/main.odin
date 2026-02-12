package main

import "core:sys/windows"
import d3d11 "vendor:directx/d3d11"
import dxgi  "vendor:directx/dxgi"
import d3dc  "vendor:directx/d3d_compiler"
import "core:os"

WIDTH  :: 640
HEIGHT :: 360

pixel_data: [HEIGHT][WIDTH]u32



wnd_proc :: proc "stdcall" (h: windows.HWND, msg: windows.UINT, w: windows.WPARAM, l: windows.LPARAM) -> windows.LRESULT {
    if msg == windows.WM_DESTROY { windows.PostQuitMessage(0); return 0 }
    return windows.DefWindowProcW(h, msg, w, l)
}

main :: proc() {

    shader_data, ok := os.read_entire_file("shader.hlsl")
    if !ok {
        return 
    }
    defer delete(shader_data) // 别忘了释放内存

    // 初始化棋盘格
    for y in 0..<HEIGHT {
        for x in 0..<WIDTH {
            pixel_data[y][x] = ((x / 16 + y / 32) % 2 == 0) ? 0xFFFFFFFF : 0xFF000000
        }
    }

    instance := cast(windows.HINSTANCE)windows.GetModuleHandleW(nil)
    wnd_class := windows.WNDCLASSW{
        lpfnWndProc = wnd_proc,
        hInstance = instance,
        lpszClassName = windows.L("Odin_Minimal_Shader"),
    }
    windows.RegisterClassW(&wnd_class)

    h := windows.CreateWindowExW(0, wnd_class.lpszClassName, windows.L("D3D11 Minimal Shader"), 
        windows.WS_VISIBLE | windows.WS_OVERLAPPEDWINDOW, 
        100, 100, WIDTH, HEIGHT, nil, nil, instance, nil)

    sd := dxgi.SWAP_CHAIN_DESC{
        BufferDesc = {Width = WIDTH, Height = HEIGHT, Format = .R8G8B8A8_UNORM},
        SampleDesc = {Count = 1},
        BufferUsage = {.RENDER_TARGET_OUTPUT},
        BufferCount = 1,
        OutputWindow = h,
        Windowed = true,
    }

    dev: ^d3d11.IDevice; ctx: ^d3d11.IDeviceContext; sc: ^dxgi.ISwapChain
    d3d11.CreateDeviceAndSwapChain(nil, .HARDWARE, nil, {}, nil, 0, d3d11.SDK_VERSION, &sd, &sc, &dev, nil, &ctx)

    // 1. 创建纹理与视图
    tex: ^d3d11.ITexture2D; srv: ^d3d11.IShaderResourceView
    sub_data := d3d11.SUBRESOURCE_DATA{pSysMem = &pixel_data[0][0], SysMemPitch = WIDTH * 4}
    td := d3d11.TEXTURE2D_DESC{WIDTH, HEIGHT, 1, 1, .R8G8B8A8_UNORM, {1, 0}, .IMMUTABLE, {.SHADER_RESOURCE}, {},{}}
    dev->CreateTexture2D(&td, &sub_data, &tex)
    dev->CreateShaderResourceView(tex, nil, &srv)

    // 2. 编译并创建 Shader
    vs_blob, ps_blob: ^d3d11.IBlob
    d3dc.Compile(raw_data(shader_data), len(shader_data), nil, nil, nil, "vs_main", "vs_5_0", 0, 0, &vs_blob, nil)
    d3dc.Compile(raw_data(shader_data), len(shader_data), nil, nil, nil, "ps_main", "ps_5_0", 0, 0, &ps_blob, nil)
    
    vs: ^d3d11.IVertexShader; ps: ^d3d11.IPixelShader
    dev->CreateVertexShader(vs_blob->GetBufferPointer(), vs_blob->GetBufferSize(), nil, &vs)
    dev->CreatePixelShader(ps_blob->GetBufferPointer(), ps_blob->GetBufferSize(), nil, &ps)

    // 3. 后缓冲视图
    bb: ^d3d11.ITexture2D; rtv: ^d3d11.IRenderTargetView
    sc->GetBuffer(0, d3d11.ITexture2D_UUID, cast(^rawptr)&bb)
    dev->CreateRenderTargetView(bb, nil, &rtv)

    msg: windows.MSG
    for {
        if windows.PeekMessageW(&msg, nil, 0, 0, windows.PM_REMOVE) {
            if msg.message == windows.WM_QUIT do break
            if msg.message == windows.WM_KEYDOWN && msg.wParam == windows.VK_ESCAPE do break
            windows.TranslateMessage(&msg); windows.DispatchMessageW(&msg)
        } else {
            vp := d3d11.VIEWPORT{0, 0, WIDTH, HEIGHT, 0, 1}
            ctx->RSSetViewports(1, &vp)
            ctx->OMSetRenderTargets(1, &rtv, nil)
            
            ctx->VSSetShader(vs, nil, 0)
            ctx->PSSetShader(ps, nil, 0)
            ctx->PSSetShaderResources(0, 1, &srv)

            ctx->IASetPrimitiveTopology(.TRIANGLELIST)
            ctx->Draw(3, 0) 
            
            sc->Present(1, {})
        }
    }
}