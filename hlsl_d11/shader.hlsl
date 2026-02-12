struct vs_out {
    float4 pos : SV_POSITION;
    float3 col : COLOR;
};

// 顶点着色器：必须输出 SV_POSITION
vs_out vs_main(uint id : SV_VertexID) {
    vs_out o;
    float2 uv = float2((id << 1) & 2, id & 2);
    o.pos = float4(uv * float2(2, -2) + float2(-1, 1), 0, 1);
    o.col = float3(uv, 1.0); // 随便给点颜色做测试
    return o;
}

// 像素着色器：输入必须匹配，输出必须是 SV_TARGET
float4 ps_main(vs_out i) : SV_TARGET {
    return float4(i.col, 1.0);
}