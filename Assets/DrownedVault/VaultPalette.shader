Shader "Blob/Drowned Vault"
{
    Properties
    {
        _Tint ("Tint", Color) = (1,1,1,1)
        _MainTex ("Surface atlas", 2D) = "white" {}
        _Glow ("Glow", Range(0, 4)) = 1.25
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" }
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows
        #pragma target 3.0

        struct Input
        {
            float4 color : COLOR;
            float2 uv_MainTex;
        };

        sampler2D _MainTex;
        half4 _Tint;
        half _Glow;

        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            // Palette RGB is sRGB. Alpha encodes matte, metal, or glow.
            half3 baseColor = IN.color.rgb;
            #ifndef UNITY_COLORSPACE_GAMMA
                baseColor = GammaToLinearSpace(baseColor);
            #endif
            half glow = step(0.75h, IN.color.a);
            half metal = step(0.25h, IN.color.a) - glow;
            o.Albedo = baseColor * _Tint.rgb * tex2D(_MainTex, IN.uv_MainTex).rrr;
            o.Metallic = 0.5h * metal;
            o.Smoothness = 0.24h + metal * 0.4h + glow * 0.25h;
            o.Emission = o.Albedo * glow * _Glow;
            o.Alpha = 1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
