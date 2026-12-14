#include "SukunaCharacter.h"
#include "CombatTypes.h"
#include "Kismet/GameplayStatics.h"
#include "Particles/ParticleSystemComponent.h"
#include "NiagaraFunctionLibrary.h"

ASukunaCharacter::ASukunaCharacter()
{
	Team = ECharacterTeam::Player;
	Health = 1200.0f;
	MaxHealth = 1200.0f;
	CursedEnergy = 800.0f;
	MaxCursedEnergy = 800.0f;
	GetCharacterMovement()->MaxWalkSpeed = 650.0f;
}

void ASukunaCharacter::BeginPlay()
{
	Super::BeginPlay();
}

void ASukunaCharacter::Cleave()
{
	PerformAttack(EAttackType::Cleave);
}

void ASukunaCharacter::Slash()
{
	PerformAttack(EAttackType::Slash);
}

void ASukunaCharacter::Dismantle()
{
	PerformAttack(EAttackType::Dismantle);
}

void ASukunaCharacter::HandToHand()
{
	PerformAttack(EAttackType::HandToHand);
}

void ASukunaCharacter::DomainExpansion_MalevolentShrine()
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

void ASukunaCharacter::OnDomainActivate()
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

void ASukunaCharacter::Fuga()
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

void ASukunaCharacter::OnFugaActivate()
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
