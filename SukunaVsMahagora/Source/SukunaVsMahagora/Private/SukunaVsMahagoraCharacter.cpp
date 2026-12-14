#include "SukunaVsMahagoraCharacter.h"
#include "CombatTypes.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Kismet/GameplayStatics.h"
#include "TimerManager.h"

ASukunaVsMahagoraCharacter::ASukunaVsMahagoraCharacter()
{
	PrimaryActorTick.bCanEverTick = true;
	PrimaryActorTick.TickInterval = 0.0f;

	GetCharacterMovement()->bOrientRotationToMovement = true;
	GetCharacterMovement()->RotationRate = FRotator(0.0f, 540.0f, 0.0f);
	GetCharacterMovement()->JumpZVelocity = 600.0f;
	GetCharacterMovement()->AirControl = 0.2f;

	Team = ECharacterTeam::Neutral;
	Health = MaxHealth;
	CursedEnergy = MaxCursedEnergy;
	CombatState = ECombatState::Idle;
}

void ASukunaVsMahagoraCharacter::BeginPlay()
{
	Super::BeginPlay();
	CombatSettings = UCombatSettings::Get();
	Health = MaxHealth;
	CursedEnergy = MaxCursedEnergy;
}

void ASukunaVsMahagoraCharacter::Tick(float DeltaTime)
{
	Super::Tick(DeltaTime);
	UpdateDomainAndFuga(DeltaTime);
}

void ASukunaVsMahagoraCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
	Super::SetupPlayerInputComponent(PlayerInputComponent);
}

void ASukunaVsMahagoraCharacter::PerformAttack(EAttackType AttackType)
{
	if (CombatState != ECombatState::Idle && CombatState != ECombatState::Attacking)
	{
		return;
	}

	if (AttackType == EAttackType::None)
	{
		return;
	}

	const FAttackData* AttackData = nullptr;
	if (CombatSettings && CombatSettings->AttackDatabase.Contains(AttackType))
	{
		AttackData = &CombatSettings->AttackDatabase[AttackType];
	}

	if (!AttackData)
	{
		return;
	}

	float CurrentTime = GetWorld()->GetTimeSeconds();
	if (CurrentTime - LastAttackTime < AttackData->Cooldown && LastAttackType == AttackType)
	{
		return;
	}

	LastAttackTime = CurrentTime;
	LastAttackType = AttackType;

	HandleAttack(AttackType);
}

void ASukunaVsMahagoraCharacter::TakeDamage(float DamageAmount, AActor* Instigator)
{
	if (!IsAlive())
	{
		return;
	}

	Health = FMath::Max(0.0f, Health - DamageAmount);

	if (Health <= 0.0f)
	{
		OnDeath();
	}
}

bool ASukunaVsMahagoraCharacter::IsAlive() const
{
	return Health > 0.0f && CombatState != ECombatState::Dead;
}

float ASukunaVsMahagoraCharacter::GetHealthPercent() const
{
	if (MaxHealth <= 0.0f) return 0.0f;
	return Health / MaxHealth;
}

void ASukunaVsMahagoraCharacter::ActivateDomainExpansion()
{
	if (bDomainActive || CursedEnergy < 200.0f)
	{
		return;
	}

	bDomainActive = true;
	DomainTimer = CombatSettings ? CombatSettings->DomainDuration : 8.0f;
	CursedEnergy = FMath::Max(0.0f, CursedEnergy - 200.0f);
	CombatState = ECombatState::InDomain;
	OnDomainActivate();
}

void ASukunaVsMahagoraCharacter::DeactivateDomainExpansion()
{
	bDomainActive = false;
	DomainTimer = 0.0f;
	if (CombatState == ECombatState::InDomain)
	{
		CombatState = ECombatState::Idle;
	}
}

void ASukunaVsMahagoraCharacter::ActivateFuga()
{
	if (bFugaActive || CursedEnergy < 100.0f)
	{
		return;
	}

	bFugaActive = true;
	FugaTimer = CombatSettings ? CombatSettings->FugaDuration : 2.0f;
	CursedEnergy = FMath::Max(0.0f, CursedEnergy - 100.0f);
	GetCharacterMovement()->MaxWalkSpeed *= CombatSettings ? CombatSettings->FugaSpeedMultiplier : 3.0f;
	CombatState = ECombatState::Idle;
	OnFugaActivate();
}

void ASukunaVsMahagoraCharacter::DeactivateFuga()
{
	bFugaActive = false;
	FugaTimer = 0.0f;
	GetCharacterMovement()->MaxWalkSpeed /= (CombatSettings ? CombatSettings->FugaSpeedMultiplier : 3.0f);
}

void ASukunaVsMahagoraCharacter::HandleAttack(EAttackType AttackType)
{
	CombatState = ECombatState::Attacking;

	if (AttackMontage.IsValid() && AttackType != EAttackType::DomainExpansion && AttackType != EAttackType::Fuga)
	{
		PlayAnimMontage(AttackMontage.Get());
	}
}

void ASukunaVsMahagoraCharacter::OnDomainActivate()
{
}

void ASukunaVsMahagoraCharacter::OnFugaActivate()
{
}

void ASukunaVsMahagoraCharacter::OnDeath()
{
	CombatState = ECombatState::Dead;
	GetCharacterMovement()->DisableMovement();
	SetActorEnableCollision(false);
}

void ASukunaVsMahagoraCharacter::UpdateDomainAndFuga(float DeltaTime)
{
	if (bDomainActive)
	{
		DomainTimer -= DeltaTime;
		if (DomainTimer <= 0.0f)
		{
			DeactivateDomainExpansion();
		}
	}

	if (bFugaActive)
	{
		FugaTimer -= DeltaTime;
		if (FugaTimer <= 0.0f)
		{
			DeactivateFuga();
		}
	}
}
