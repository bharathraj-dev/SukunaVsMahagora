#include "MahagoraCharacter.h"
#include "CombatTypes.h"
#include "Kismet/GameplayStatics.h"
#include "NiagaraFunctionLibrary.h"

AMahagoraCharacter::AMahagoraCharacter()
{
	Team = ECharacterTeam::Enemy;
	Health = 1400.0f;
	MaxHealth = 1400.0f;
	CursedEnergy = 900.0f;
	MaxCursedEnergy = 900.0f;
	GetCharacterMovement()->MaxWalkSpeed = 600.0f;
}

void AMahagoraCharacter::BeginPlay()
{
	Super::BeginPlay();
}

void AMahagoraCharacter::Cleave()
{
	PerformAttack(EAttackType::Cleave);
}

void AMahagoraCharacter::Slash()
{
	PerformAttack(EAttackType::Slash);
}

void AMahagoraCharacter::Dismantle()
{
	PerformAttack(EAttackType::Dismantle);
}

void AMahagoraCharacter::HandToHand()
{
	PerformAttack(EAttackType::HandToHand);
}

void AMahagoraCharacter::DomainExpansion()
{
	ActivateDomainExpansion();
	if (DomainVFX.IsValid())
	{
		UNiagaraFunctionLibrary::SpawnSystemAtLocation(
			GetWorld(),
			UNiagaraSystem::StaticClass(),
			GetActorLocation(),
			GetActorRotation(),
			FVector(1.0f),
			true,
			true,
			ENCPoolMethod::None
		);
	}
}

void AMahagoraCharacter::OnDomainActivate()
{
	if (DomainVFX.IsValid())
	{
		UNiagaraFunctionLibrary::SpawnSystemAtLocation(
			GetWorld(),
			UNiagaraSystem::StaticClass(),
			GetActorLocation(),
			GetActorRotation(),
			FVector(1.0f),
			true,
			true,
			ENCPoolMethod::None
		);
	}
}

void AMahagoraCharacter::Fuga()
{
	ActivateFuga();
	if (FugaVFX.IsValid())
	{
		UNiagaraFunctionLibrary::SpawnSystemAtLocation(
			GetWorld(),
			UNiagaraSystem::StaticClass(),
			GetActorLocation(),
			GetActorRotation(),
			FVector(1.0f),
			true,
			true,
			ENCPoolMethod::None
		);
	}
}

void AMahagoraCharacter::OnFugaActivate()
{
	if (FugaVFX.IsValid())
	{
		UNiagaraFunctionLibrary::SpawnSystemAtLocation(
			GetWorld(),
			UNiagaraSystem::StaticClass(),
			GetActorLocation(),
			GetActorRotation(),
			FVector(1.0f),
			true,
			true,
			ENCPoolMethod::None
		);
	}
}
