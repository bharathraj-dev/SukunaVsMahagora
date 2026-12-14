#include "AttackComponent.h"
#include "CombatTypes.h"
#include "Kismet/GameplayStatics.h"

UAttackComponent::UAttackComponent()
{
	PrimaryComponentTick.bCanEverTick = true;
	PrimaryComponentTick.TickInterval = 0.0f;
}

void UAttackComponent::BeginPlay()
{
	Super::BeginPlay();
	CombatSettings = UCombatSettings::Get();
}

void UAttackComponent::ExecuteAttack(EAttackType AttackType, AActor* Instigator, AActor* Target)
{
	if (!CombatSettings || !CombatSettings->AttackDatabase.Contains(AttackType))
	{
		return;
	}

	const FAttackData& AttackData = CombatSettings->AttackDatabase[AttackType];

	float CurrentTime = GetWorld()->GetTimeSeconds();
	if (AttackCooldownTimers.Contains(AttackType))
	{
		float Remaining = AttackCooldownTimers[AttackType] - CurrentTime;
		if (Remaining > 0.0f)
		{
			return;
		}
	}

	AttackCooldownTimers[AttackType] = CurrentTime + AttackData.Cooldown;

	if (Target && Instigator)
	{
		UGameplayStatics::ApplyDamage(Target, AttackData.Damage, nullptr, Instigator, nullptr);
	}
}

bool UAttackComponent::IsAttackReady(EAttackType AttackType) const
{
	if (!CombatSettings || !CombatSettings->AttackDatabase.Contains(AttackType))
	{
		return false;
	}

	float CurrentTime = GetWorld()->GetTimeSeconds();
	if (AttackCooldownTimers.Contains(AttackType))
	{
		float Remaining = AttackCooldownTimers[AttackType] - CurrentTime;
		if (Remaining > 0.0f)
		{
			return false;
		}
	}

	return true;
}

float UAttackComponent::GetRemainingCooldown(EAttackType AttackType) const
{
	if (!AttackCooldownTimers.Contains(AttackType))
	{
		return 0.0f;
	}

	float CurrentTime = GetWorld()->GetTimeSeconds();
	return FMath::Max(0.0f, AttackCooldownTimers[AttackType] - CurrentTime);
}
