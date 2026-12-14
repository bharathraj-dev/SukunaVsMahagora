#pragma once

#include "CoreMinimal.h"
#include "CombatTypes.generated.h"

UENUM(BlueprintType)
enum class EAttackType : uint8
{
	None,
	Cleave,
	Slash,
	Dismantle,
	HandToHand,
	DomainExpansion,
	Fuga
};

UENUM(BlueprintType)
enum class ECombatState : uint8
{
	Idle,
	Attacking,
	Dodging,
	Blocking,
	Stunned,
	InDomain,
	Dead
};

UENUM(BlueprintType)
enum class ECharacterTeam : uint8
{
	Player,
	Enemy,
	Neutral
};

USTRUCT(BlueprintType)
struct FAttackData
{
	GENERATED_BODY()

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Attack")
	EAttackType AttackType = EAttackType::None;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Attack")
	float Damage = 20.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Attack")
	float Knockback = 400.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Attack")
	float StunDuration = 0.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Attack")
	float AnimationMontageSlotDuration = 1.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Attack")
	float Cooldown = 0.5f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Attack")
	bool bCanCombo = true;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Attack")
	TSoftObjectPtr<class UAnimMontage> AttackMontage;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Attack")
	TSoftObjectPtr<class UParticleSystem> VFX;
};

USTRUCT(BlueprintType)
struct FComboSequence
{
	GENERATED_BODY()

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Combo")
	TArray<EAttackType> AttackSequence;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Combo")
	float ComboWindow = 0.5f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadWrite, Category = "Combo")
	FAttackData FinisherAttack;
};

UCLASS()
class SUKUNAVSMAGORA_API UCombatSettings : public UObject
{
	GENERATED_BODY()

public:
	static UCombatSettings* Get();

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Combat")
	TMap<EAttackType, FAttackData> AttackDatabase;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Combo")
	TArray<FComboSequence> ComboDatabase;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Domain")
	float DomainDuration = 8.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Domain")
	float DomainCooldown = 60.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Fuga")
	float FugaSpeedMultiplier = 3.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Fuga")
	float FugaDuration = 2.0f;
};
