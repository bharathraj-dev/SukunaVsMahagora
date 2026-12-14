#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "CombatTypes.h"
#include "AttackComponent.generated.h"

UCLASS(ClassGroup=(Custom), meta=(BlueprintSpawnableComponent))
class SUKUNAVSMAGORA_API UAttackComponent : public UActorComponent
{
	GENERATED_BODY()

public:
	UAttackComponent();

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void ExecuteAttack(EAttackType AttackType, AActor* Instigator, AActor* Target);

	UFUNCTION(BlueprintCallable, Category = "Combat")
	bool IsAttackReady(EAttackType AttackType) const;

	UFUNCTION(BlueprintCallable, Category = "Combat")
	float GetRemainingCooldown(EAttackType AttackType) const;

protected:
	virtual void BeginPlay() override;

private:
	UPROPERTY()
	TMap<EAttackType, float> AttackCooldownTimers;

	UPROPERTY()
	UCombatSettings* CombatSettings;
};
