package main

import "core:fmt"
import "core:time"
import win "core:sys/windows"

main :: proc() {
    // 注释掉下面两行对比效果
    win.timeBeginPeriod(1)
    defer win.timeEndPeriod(1)

    for i in 1..=20 {
        start := time.tick_now()
        win.Sleep(16)  // 目标 ≈16 ms (60 fps)
        end   := time.tick_now()

        ms := f64(time.tick_diff(start, end)) / f64(time.Millisecond)
        fmt.printf("Sleep(16) 实际: %.1f ms\n", ms)
    }
}