using UnrealBuildTool;

public class SukunaVsMahagora : ModuleRules
{
	public SukunaVsMahagora(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;

		PublicDependencyModuleNames.AddRange(new string[] {
			"Core",
			"CoreUObject",
			"Engine",
			"InputCore",
			"EnhancedInput",
			"Niagara",
			"PhysicsCore",
			"NavigationSystem",
			"AIModule",
			"GameplayAbilities",
			"GameplayTags",
			"GameplayTasks",
			"Slate",
			"SlateCore",
			"UMG"
		});

		PrivateDependencyModuleNames.AddRange(new string[] { });

		PublicIncludePaths.AddRange(new string[] { "SukunaVsMahagora/Public" });
		PrivateIncludePaths.AddRange(new string[] { "SukunaVsMahagora/Private" });

		if (Target.bBuildDeveloperTools || Target.Configuration != UnrealTargetConfiguration.Shipping)
		{
			PublicDependencyModuleNames.AddRange(new string[] { "LogVisualization" });
		}

		bUseUnity = false;
		bUsePrecompiled = true;
	}
}
