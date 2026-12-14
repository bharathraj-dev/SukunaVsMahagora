#include "DomainComponent.h"
#include "CombatTypes.h"

UDomainComponent::UDomainComponent()
{
	PrimaryComponentTick.bCanEverTick = true;
}

void UDomainComponent::BeginPlay()
{
	Super::BeginPlay();
	CombatSettings = UCombatSettings::Get();
}

void UDomainComponent::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(DeltaTime, TickType, ThisTickFunction);

	if (bDomainActive)
	{
		DomainTimer -= DeltaTime;
		if (DomainTimer <= 0.0f)
		{
			DeactivateDomain();
		}
	}
}

bool UDomainComponent::ActivateDomain(float Duration, float CursedEnergyCost)
{
	if (bDomainActive)
	{
		return false;
	}

	bDomainActive = true;
	DomainTimer = Duration;
	return true;
}

void UDomainComponent::DeactivateDomain()
{
	bDomainActive = false;
	DomainTimer = 0.0f;
}

bool UDomainComponent::IsDomainActive() const
{
	return bDomainActive;
}

float UDomainComponent::GetRemainingDuration() const
{
	return DomainTimer;
}
