#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "FugaComponent.generated.h"

UCLASS(ClassGroup=(Custom), meta=(BlueprintSpawnableComponent))
class SUKUNAVSMAGORA_API UFugaComponent : public UActorComponent
{
	GENERATED_BODY()

public:
	UFugaComponent();

	UFUNCTION(BlueprintCallable, Category = "Fuga")
	bool ActivateFuga(float Duration, float SpeedMultiplier, float CursedEnergyCost);

	UFUNCTION(BlueprintCallable, Category = "Fuga")
	void DeactivateFuga();

	UFUNCTION(BlueprintCallable, Category = "Fuga")
	bool IsFugaActive() const;

protected:
	virtual void BeginPlay() override;
	virtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

private:
	UPROPERTY()
	bool bFugaActive = false;

	UPROPERTY()
	float FugaTimer = 0.0f;

	UPROPERTY()
	float OriginalWalkSpeed = 0.0f;

	UPROPERTY()
	UCombatSettings* CombatSettings;
};
