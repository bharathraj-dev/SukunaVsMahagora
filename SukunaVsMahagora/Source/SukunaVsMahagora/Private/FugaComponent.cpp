#include "FugaComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "CombatTypes.h"

UFugaComponent::UFugaComponent()
{
	PrimaryComponentTick.bCanEverTick = true;
}

void UFugaComponent::BeginPlay()
{
	Super::BeginPlay();
	CombatSettings = UCombatSettings::Get();

	if (AActor* Owner = GetOwner())
	{
		if (ACharacter* Char = Cast<ACharacter>(Owner))
		{
			OriginalWalkSpeed = Char->GetCharacterMovement()->MaxWalkSpeed;
		}
	}
}

void UFugaComponent::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(DeltaTime, TickType, ThisTickFunction);

	if (bFugaActive)
	{
		FugaTimer -= DeltaTime;
		if (FugaTimer <= 0.0f)
		{
			DeactivateFuga();
		}
	}
}

bool UFugaComponent::ActivateFuga(float Duration, float SpeedMultiplier, float CursedEnergyCost)
{
	if (bFugaActive)
	{
		return false;
	}

	if (AActor* Owner = GetOwner())
	{
		if (ACharacter* Char = Cast<ACharacter>(Owner))
		{
			OriginalWalkSpeed = Char->GetCharacterMovement()->MaxWalkSpeed;
			Char->GetCharacterMovement()->MaxWalkSpeed *= SpeedMultiplier;
		}
	}

	bFugaActive = true;
	FugaTimer = Duration;
	return true;
}

void UFugaComponent::DeactivateFuga()
{
	bFugaActive = false;
	FugaTimer = 0.0f;

	if (AActor* Owner = GetOwner())
	{
		if (ACharacter* Char = Cast<ACharacter>(Owner))
		{
			Char->GetCharacterMovement()->MaxWalkSpeed = OriginalWalkSpeed;
		}
	}
}

bool UFugaComponent::IsFugaActive() const
{
	return bFugaActive;
}
