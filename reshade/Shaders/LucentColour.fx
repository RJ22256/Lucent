// Lucent Colour: vibrance, saturation, contrast, brightness, gamma and white balance in one pass.
// BSD 3-Clause (Copyright 2026 RJ22256, part of Lucent).
#include "LucentCommon.fxh"

uniform float Vibrance <
    ui_type = "slider"; ui_min = -1.0; ui_max = 1.0; ui_step = 0.01;
    ui_label = "Vibrance";
    ui_tooltip = "Saturates the dull colours more than the vivid ones (skin keeps its tone).";
> = 0.15;
uniform float Saturation <
    ui_type = "slider"; ui_min = 0.0; ui_max = 2.0; ui_step = 0.01;
    ui_label = "Saturation";
> = 1.0;
uniform float Contrast <
    ui_type = "slider"; ui_min = 0.5; ui_max = 1.5; ui_step = 0.01;
    ui_label = "Contrast";
> = 1.0;
uniform float Brightness <
    ui_type = "slider"; ui_min = -0.25; ui_max = 0.25; ui_step = 0.005;
    ui_label = "Brightness";
> = 0.0;
uniform float Gamma <
    ui_type = "slider"; ui_min = 0.6; ui_max = 1.6; ui_step = 0.01;
    ui_label = "Gamma";
    ui_tooltip = "Above 1 lifts the shadows, below 1 deepens them.";
> = 1.0;
uniform float Temperature <
    ui_type = "slider"; ui_min = -1.0; ui_max = 1.0; ui_step = 0.01;
    ui_label = "White balance";
    ui_tooltip = "Negative is cooler (bluer), positive is warmer.";
> = 0.0;

float3 ColourPS(float4 position : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 c = tex2D(Lucent::BackBuffer, uv).rgb;

    const float spread = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
    c = lerp(Lucent::Luma(c).xxx, c, 1.0 + Vibrance * (1.0 - spread));
    c = lerp(Lucent::Luma(c).xxx, c, Saturation);
    c = (c - 0.5) * Contrast + 0.5 + Brightness;
    c = pow(saturate(c), 1.0 / Gamma);
    c *= float3(1.0 + 0.08 * Temperature, 1.0, 1.0 - 0.08 * Temperature);
    return saturate(c);
}

technique LucentColour <
    ui_label = "Lucent Colour";
    ui_tooltip = "Vibrance, saturation, contrast, brightness, gamma and white balance.";
>
{
    pass
    {
        VertexShader = Lucent::FullscreenVS;
        PixelShader = ColourPS;
    }
}
