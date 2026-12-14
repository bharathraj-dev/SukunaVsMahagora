using UnrealBuildTool;
using System.Collections.Generic;

public class SukunaVsMahagoraTarget : TargetRules
{
	public SukunaVsMahagoraTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		DefaultBuildSettings = BuildSettingsVersion.V2;
		ExtraModuleNames.Add("SukunaVsMahagora");
		bUseUnityBuild = false;
	}
}
