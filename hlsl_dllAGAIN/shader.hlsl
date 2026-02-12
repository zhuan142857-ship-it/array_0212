struct vs_out {
    float4 pos : SV_POSITION;
    float3 col : COLOR;
};

// 頂點著色器：使用 SV_VertexID 產生全屏三角形（不需要頂點緩衝區）
vs_out vs_main(uint id : SV_VertexID) {
    vs_out o;
    // 用 id (0,1,2) 產生三個頂點，覆蓋整個 NDC 空間 (-1~1)
    float2 uv = float2((id << 1) & 2, id & 2);

    //o.pos = float4(uv * float2(2, -2) + float2(-1, 1), 0, 1);
    //o.pos = float4(uv * float2(0.8, -0.8) + float2(0.0, 0.0), 0, 1);  // 縮小到畫面中央約 80% 大小

    float2 positions[3] = {
    float2(-0.5, +0.5),
    float2(+0.5, +0.5),
    float2( 0.0, -0.5)
};
o.pos = float4(positions[id], 0, 1);
    
    // 給每個頂點一個顏色（可視化用，也可以改成其他）
    o.col = float3(uv, 1.0);
    return o;
}

// 像素著色器：直接輸出頂點傳來的顏色
float4 ps_main(vs_out i) : SV_TARGET {
    return float4(i.col, 1.0);
}