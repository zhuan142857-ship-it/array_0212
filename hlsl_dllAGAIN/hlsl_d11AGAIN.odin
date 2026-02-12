package main

import "core:fmt"
import "core:sys/windows"
import "core:os"
import d3d11 "vendor:directx/d3d11"
import dxgi  "vendor:directx/dxgi"
import d3dc  "vendor:directx/d3d_compiler"

WIDTH  :: 640
HEIGHT :: 360

wnd_proc :: proc "stdcall" (hwnd: windows.HWND, msg: windows.UINT, wParam: windows.WPARAM, lParam: windows.LPARAM) -> windows.LRESULT {
    switch msg {
    case windows.WM_DESTROY:
        windows.PostQuitMessage(0)
        return 0
    }
    return windows.DefWindowProcW(hwnd, msg, wParam, lParam)
}

main :: proc() {
    instance := cast(windows.HINSTANCE) windows.GetModuleHandleW(nil)

    wnd_class := windows.WNDCLASSW{
        style         = windows.CS_HREDRAW | windows.CS_VREDRAW,
        lpfnWndProc   = wnd_proc,
        hInstance     = instance,
        hbrBackground = cast(windows.HBRUSH)(windows.GetStockObject(windows.WHITE_BRUSH)),
        lpszClassName = windows.L("OdinWindowClass"),
    }

    if windows.RegisterClassW(&wnd_class) == 0 {
        fmt.eprintf("RegisterClassW 失敗\n")
        return
    }

    hwnd := windows.CreateWindowExW(
        0,
        wnd_class.lpszClassName,
        windows.L("Odin 測試窗口"),
        windows.WS_OVERLAPPEDWINDOW | windows.WS_VISIBLE,
        windows.CW_USEDEFAULT, windows.CW_USEDEFAULT,
        WIDTH, HEIGHT,
        nil, nil, instance, nil,
    )

    if hwnd == nil {
        fmt.eprintf("CreateWindowExW 失敗\n")
        return
    }

    sd := dxgi.SWAP_CHAIN_DESC{
        BufferDesc = {Width = WIDTH, Height = HEIGHT, Format = .R8G8B8A8_UNORM},
        SampleDesc = {Count = 1},
        BufferUsage = {.RENDER_TARGET_OUTPUT},
        BufferCount = 1,
        OutputWindow = hwnd,
        Windowed = true,
    }

    dev: ^d3d11.IDevice
    ctx: ^d3d11.IDeviceContext
    sc: ^dxgi.ISwapChain

    hr := d3d11.CreateDeviceAndSwapChain(
        nil,
        .HARDWARE,
        nil,
        {},
        nil, 0,
        d3d11.SDK_VERSION,
        &sd,
        &sc,
        &dev,
        nil,
        &ctx,
    )

    if hr < 0 {
        fmt.eprintf("CreateDeviceAndSwapChain 失敗: 0x%X\n", hr)
        return
    }

    bb: ^d3d11.ITexture2D
    rtv: ^d3d11.IRenderTargetView

    sc->GetBuffer(0, d3d11.ITexture2D_UUID, cast(^rawptr)&bb)
    dev->CreateRenderTargetView(bb, nil, &rtv)

    shader_data, ok := os.read_entire_file("shader.hlsl")
    if !ok {
        fmt.eprintf("讀取 shader.hlsl 失敗\n")
        return
    }
    defer delete(shader_data)

    vs_blob, ps_blob: ^d3d11.IBlob

    hr = d3dc.Compile(
        raw_data(shader_data), len(shader_data),
        nil, nil, nil,
        "vs_main", "vs_5_0", 0, 0,
        &vs_blob, nil,
    )
    if hr < 0 {
        fmt.eprintf("VS 編譯失敗: 0x%X\n", hr)
        return
    }

    hr = d3dc.Compile(
        raw_data(shader_data), len(shader_data),
        nil, nil, nil,
        "ps_main", "ps_5_0", 0, 0,
        &ps_blob, nil,
    )
    if hr < 0 {
        fmt.eprintf("PS 編譯失敗: 0x%X\n", hr)
        return
    }

    vs: ^d3d11.IVertexShader
    ps: ^d3d11.IPixelShader

    dev->CreateVertexShader(vs_blob->GetBufferPointer(), vs_blob->GetBufferSize(), nil, &vs)
    dev->CreatePixelShader(ps_blob->GetBufferPointer(), ps_blob->GetBufferSize(), nil, &ps)

    if vs_blob != nil { vs_blob->Release() }
    if ps_blob != nil { ps_blob->Release() }

    msg: windows.MSG
    for {
        if windows.PeekMessageW(&msg, nil, 0, 0, windows.PM_REMOVE) {
            if msg.message == windows.WM_QUIT do break
            if msg.wParam == windows.VK_ESCAPE do break
            windows.TranslateMessage(&msg)
            windows.DispatchMessageW(&msg)
        } else {
            vp := d3d11.VIEWPORT{0,0, f32(WIDTH), f32(HEIGHT), 0, 1}
            ctx->RSSetViewports(1, &vp)

            ctx->OMSetRenderTargets(1, &rtv, nil)

            clear_color := [4]f32{1.0, 0.2, 0.4, 1.0}
            ctx->ClearRenderTargetView(rtv, &clear_color)

            ctx->IASetPrimitiveTopology(.TRIANGLELIST)
            ctx->VSSetShader(vs, nil, 0)
            ctx->PSSetShader(ps, nil, 0)
            ctx->Draw(4, 0)

            sc->Present(1, {})
        }
    }


    if ps != nil { ps->Release() }
    if vs != nil { vs->Release() }
    if rtv != nil { rtv->Release() }
    if bb != nil { bb->Release() }
    if ctx != nil { ctx->Release() }
    if dev != nil { dev->Release() }
    if sc != nil { sc->Release() }

}