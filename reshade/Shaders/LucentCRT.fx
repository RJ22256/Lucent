// Lucent CRT: a tube television for retro games, with scanlines, a phosphor mask, a curved screen and dark corners.
// BSD 3-Clause (Copyright 2026 RJ22256, part of Lucent).
#include "LucentCommon.fxh"

uniform float Scanlines <
    ui_type = "slider"; ui_min = 0.0; ui_max = 1.0; ui_step = 0.01;
    ui_label = "Scanlines";
> = 0.35;
uniform float LineCount <
    ui_type = "slider"; ui_min = 224.0; ui_max = 1080.0; ui_step = 1.0;
    ui_label = "Lines";
    ui_tooltip = "The console's own line count: 240 for the 8- and 16-bit consoles, 480 for the PS2 and Dreamcast.";
> = 480.0;
uniform float Mask <
    ui_type = "slider"; ui_min = 0.0; ui_max = 0.5; ui_step = 0.01;
    ui_label = "Phosphor mask";
> = 0.12;
uniform float Curvature <
    ui_type = "slider"; ui_min = 0.0; ui_max = 0.3; ui_step = 0.005;
    ui_label = "Curvature";
> = 0.06;
uniform float Corners <
    ui_type = "slider"; ui_min = 0.0; ui_max = 1.0; ui_step = 0.01;
    ui_label = "Dark corners";
> = 0.3;

float3 CrtPS(float4 position : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 centred = uv * 2.0 - 1.0;
    centred *= 1.0 + Curvature * dot(centred.yx, centred.yx) * 0.25;
    const float2 tube = centred * 0.5 + 0.5;
    if (tube.x < 0.0 || tube.x > 1.0 || tube.y < 0.0 || tube.y > 1.0)
        return float3(0.0, 0.0, 0.0);

    float3 c = tex2D(Lucent::BackBuffer, tube).rgb;

    const float line = sin(tube.y * LineCount * 3.14159265) * 0.5 + 0.5;
    c *= lerp(1.0, 0.55 + 0.45 * line, Scanlines);

    const int column = int(position.x) % 3;
    const float dim = 1.0 - Mask;
    const float3 phosphor = column == 0 ? float3(1.0, dim, dim) : (column == 1 ? float3(dim, 1.0, dim) : float3(dim, dim, 1.0));
    c *= phosphor * (1.0 + Mask * 0.5);

    c *= saturate(1.0 - Corners * dot(centred, centred) * 0.5);
    return saturate(c);
}

technique LucentCRT <
    ui_label = "Lucent CRT";
    ui_tooltip = "Scanlines, phosphor mask and a curved screen for retro consoles.";
>
{
    pass
    {
        VertexShader = Lucent::FullscreenVS;
        PixelShader = CrtPS;
    }
}
