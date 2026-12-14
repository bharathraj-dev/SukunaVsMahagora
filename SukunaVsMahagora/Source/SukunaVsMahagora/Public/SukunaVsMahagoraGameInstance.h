#pragma once

#include "CoreMinimal.h"
#include "Engine/GameInstance.h"
#include "CombatTypes.h"
#include "SukunaVsMahagoraGameInstance.generated.h"

UCLASS()
class SUKUNAVSMAGORA_API USukunaVsMahagoraGameInstance : public UGameInstance
{
	GENERATED_BODY()

public:
	USukunaVsMahagoraGameInstance();

	virtual void Init() override;

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void LoadAttackDatabase();

	UFUNCTION(BlueprintCallable, Category = "Combat")
	FAttackData GetAttackData(EAttackType AttackType) const;

private:
	UPROPERTY()
	TMap<EAttackType, FAttackData> LoadedAttacks;
};
