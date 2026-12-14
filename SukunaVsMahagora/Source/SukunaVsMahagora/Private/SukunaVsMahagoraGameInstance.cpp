#include "SukunaVsMahagoraGameInstance.h"
#include "CombatTypes.h"

USukunaVsMahagoraGameInstance::USukunaVsMahagoraGameInstance()
{
}

void USukunaVsMahagoraGameInstance::Init()
{
	Super::Init();
	LoadAttackDatabase();
}

void USukunaVsMahagoraGameInstance::LoadAttackDatabase()
{
	UCombatSettings* Settings = UCombatSettings::Get();
	if (Settings)
	{
		LoadedAttacks = Settings->AttackDatabase;
	}
}

FAttackData USukunaVsMahagoraGameInstance::GetAttackData(EAttackType AttackType) const
{
	if (LoadedAttacks.Contains(AttackType))
	{
		return LoadedAttacks[AttackType];
	}
	return FAttackData();
}
