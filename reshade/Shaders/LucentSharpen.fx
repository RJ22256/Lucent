// Lucent Sharpen: contrast-adaptive sharpening. Edges that are already sharp are sharpened less, so the picture
// gains detail without halos. Written for Lucent after the published idea of AMD's contrast adaptive sharpening.
// BSD 3-Clause (Copyright 2026 RJ22256, part of Lucent).
#include "LucentCommon.fxh"

uniform float Strength <
    ui_type = "slider"; ui_min = 0.0; ui_max = 1.0; ui_step = 0.01;
    ui_label = "Strength";
    ui_tooltip = "How much detail is brought out. 0.3 suits a 4K capture; raise it for 1080p.";
> = 0.3;

float3 SharpenPS(float4 position : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    const float3 b = tex2D(Lucent::BackBuffer, uv, int2( 0, -1)).rgb;
    const float3 d = tex2D(Lucent::BackBuffer, uv, int2(-1,  0)).rgb;
    const float3 e = tex2D(Lucent::BackBuffer, uv).rgb;
    const float3 f = tex2D(Lucent::BackBuffer, uv, int2( 1,  0)).rgb;
    const float3 h = tex2D(Lucent::BackBuffer, uv, int2( 0,  1)).rgb;

    const float3 lo = min(min(min(d, e), min(f, b)), h);
    const float3 hi = max(max(max(d, e), max(f, b)), h);
    // Room to sharpen: small where the neighbourhood already spans the range.
    float3 amount = saturate(min(lo, 2.0 - hi) / max(hi, 1e-5));
    amount = sqrt(amount);
    const float3 w = amount * (-1.0 / lerp(8.0, 5.0, Strength));
    const float3 sharpened = (b * w + d * w + f * w + h * w + e) / (1.0 + 4.0 * w);
    return saturate(sharpened);
}

technique LucentSharpen <
    ui_label = "Lucent Sharpen";
    ui_tooltip = "Contrast-adaptive sharpening for the capture picture.";
>
{
    pass
    {
        VertexShader = Lucent::FullscreenVS;
        PixelShader = SharpenPS;
    }
}
