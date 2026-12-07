// Lucent shader pack for ReShade: what every Lucent effect shares. BSD 3-Clause, like ReShade
// (Copyright 2026 RJ22256, part of Lucent: https://github.com/RJ22256/Lucent).
#pragma once

namespace Lucent
{
    texture BackBufferTex : COLOR;
    sampler BackBuffer { Texture = BackBufferTex; };

    // One triangle that covers the screen.
    void FullscreenVS(in uint id : SV_VertexID, out float4 position : SV_Position, out float2 texcoord : TEXCOORD)
    {
        texcoord.x = (id == 2) ? 2.0 : 0.0;
        texcoord.y = (id == 1) ? 2.0 : 0.0;
        position = float4(texcoord * float2(2.0, -2.0) + float2(-1.0, 1.0), 0.0, 1.0);
    }

    float Luma(float3 c)
    {
        return dot(c, float3(0.2126, 0.7152, 0.0722));
    }

    float2 PixelSize()
    {
        return float2(BUFFER_RCP_WIDTH, BUFFER_RCP_HEIGHT);
    }
}
