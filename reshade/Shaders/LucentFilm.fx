// Lucent Film: film grain, vignette and a little lens colour fringing, for a cinematic look.
// BSD 3-Clause (Copyright 2026 RJ22256, part of Lucent).
#include "LucentCommon.fxh"

uniform float Grain <
    ui_type = "slider"; ui_min = 0.0; ui_max = 0.2; ui_step = 0.005;
    ui_label = "Grain";
> = 0.035;
uniform float Vignette <
    ui_type = "slider"; ui_min = 0.0; ui_max = 1.0; ui_step = 0.01;
    ui_label = "Vignette";
> = 0.25;
uniform float Fringe <
    ui_type = "slider"; ui_min = 0.0; ui_max = 3.0; ui_step = 0.05;
    ui_label = "Colour fringing";
    ui_tooltip = "Pixels of red and blue separation at the edges of the picture.";
> = 0.0;
uniform float Timer < source = "timer"; >;

float Noise(float2 co)
{
    return frac(sin(dot(co, float2(12.9898, 78.233))) * 43758.5453);
}

float3 FilmPS(float4 position : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    const float2 fromCentre = uv - 0.5;
    const float2 shift = fromCentre * Lucent::PixelSize() * Fringe * 2.0;
    float3 c;
    c.r = tex2D(Lucent::BackBuffer, uv + shift).r;
    c.g = tex2D(Lucent::BackBuffer, uv).g;
    c.b = tex2D(Lucent::BackBuffer, uv - shift).b;

    const float n = Noise(position.xy + frac(Timer * 0.001) * 113.0) - 0.5;
    c += n * Grain;
    c *= saturate(1.0 - dot(fromCentre, fromCentre) * Vignette * 2.0);
    return saturate(c);
}

technique LucentFilm <
    ui_label = "Lucent Film";
    ui_tooltip = "Film grain, vignette and colour fringing.";
>
{
    pass
    {
        VertexShader = Lucent::FullscreenVS;
        PixelShader = FilmPS;
    }
}
