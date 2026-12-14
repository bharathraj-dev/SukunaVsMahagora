#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "CombatTypes.h"
#include "SukunaVsMahagoraCharacter.generated.h"

class UCombatSettings;

UCLASS()
class SUKUNAVSMAGORA_API ASukunaVsMahagoraCharacter : public ACharacter
{
	GENERATED_BODY()

public:
	ASukunaVsMahagoraCharacter();

protected:
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaTime) override;
	virtual void SetupPlayerInputComponent(class UInputComponent* PlayerInputComponent) override;

public:
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Combat")
	ECharacterTeam Team = ECharacterTeam::Neutral;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Combat")
	ECombatState CombatState = ECombatState::Idle;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Combat")
	float Health = 1000.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Combat")
	float MaxHealth = 1000.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Combat")
	float CursedEnergy = 500.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Combat")
	float MaxCursedEnergy = 500.0f;

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void PerformAttack(EAttackType AttackType);

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void TakeDamage(float DamageAmount, AActor* Instigator);

	UFUNCTION(BlueprintCallable, Category = "Combat")
	bool IsAlive() const;

	UFUNCTION(BlueprintPure, Category = "Combat")
	float GetHealthPercent() const;

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void ActivateDomainExpansion();

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void DeactivateDomainExpansion();

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void ActivateFuga();

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void DeactivateFuga();

protected:
	UPROPERTY()
	class UCombatSettings* CombatSettings;

	UPROPERTY()
	float DomainTimer = 0.0f;

	UPROPERTY()
	float FugaTimer = 0.0f;

	UPROPERTY()
	bool bDomainActive = false;

	UPROPERTY()
	bool bFugaActive = false;

	UPROPERTY()
	float LastAttackTime = 0.0f;

	UPROPERTY()
	EAttackType LastAttackType = EAttackType::None;

	virtual void HandleAttack(EAttackType AttackType);
	virtual void OnDomainActivate();
	virtual void OnFugaActivate();
	virtual void OnDeath();

	UFUNCTION()
	void UpdateDomainAndFuga(float DeltaTime);
};
