#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "DomainComponent.generated.h"

UCLASS(ClassGroup=(Custom), meta=(BlueprintSpawnableComponent))
class SUKUNAVSMAGORA_API UDomainComponent : public UActorComponent
{
	GENERATED_BODY()

public:
	UDomainComponent();

	UFUNCTION(BlueprintCallable, Category = "Domain")
	bool ActivateDomain(float Duration, float CursedEnergyCost);

	UFUNCTION(BlueprintCallable, Category = "Domain")
	void DeactivateDomain();

	UFUNCTION(BlueprintCallable, Category = "Domain")
	bool IsDomainActive() const;

	UFUNCTION(BlueprintCallable, Category = "Domain")
	float GetRemainingDuration() const;

protected:
	virtual void BeginPlay() override;
	virtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

private:
	UPROPERTY()
	bool bDomainActive = false;

	UPROPERTY()
	float DomainTimer = 0.0f;

	UPROPERTY()
	UCombatSettings* CombatSettings;
};
