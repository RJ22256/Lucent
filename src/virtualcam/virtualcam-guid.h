// Lucent's own device identity: distinct from OBS's camera, from Veyra's and from PushFPS's (whose
// {71E63D77-9E79-4521-86FE-02828B7682CA} this replaced), so all of them can be installed side by side and none
// ever replaces or removes another. Do not change across updates.
#pragma once
#include <guiddef.h>
inline constexpr GUID CLSID_Veyra_VirtualVideo={0xa31f5975,0xaf71,0x410f,{0x97,0x3d,0x22,0x0d,0xe8,0xb6,0xa0,0xd0}};
inline constexpr wchar_t VeyraCameraClsid[]=L"{A31F5975-AF71-410F-973D-220DE8B6A0D0}";
inline constexpr wchar_t VeyraCameraName[]=L"Lucent Virtual Camera";
