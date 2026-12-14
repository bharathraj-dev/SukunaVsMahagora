#include "SukunaVsMahagoraPlayerController.h"
#include "SukunaCharacter.h"
#include "MahagoraCharacter.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"

ASukunaVsMahagoraPlayerController::ASukunaVsMahagoraPlayerController()
{
}

void ASukunaVsMahagoraPlayerController::BeginPlay()
{
	Super::BeginPlay();

	if (ACharacter* Char = Cast<ACharacter>(GetPawn()))
	{
		SukunaChar = Cast<ASukunaCharacter>(Char);
		MahagoraChar = Cast<AMahagoraCharacter>(Char);
	}

	if (SukunaChar)
	{
		BindSukunaInputs();
	}
	else if (MahagoraChar)
	{
		BindMahagoraInputs();
	}
}

void ASukunaVsMahagoraPlayerController::SetupInputComponent()
{
	Super::SetupInputComponent();
}

void ASukunaVsMahagoraPlayerController::BindSukunaInputs()
{
	InputComponent->BindAction("Sukuna_Cleave", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnCleave);
	InputComponent->BindAction("Sukuna_Slash", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnSlash);
	InputComponent->BindAction("Sukuna_Dismantle", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnDismantle);
	InputComponent->BindAction("Sukuna_HandToHand", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnHandToHand);
	InputComponent->BindAction("Sukuna_Domain", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnDomain);
	InputComponent->BindAction("Sukuna_Fuga", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnFuga);
}

void ASukunaVsMahagoraPlayerController::BindMahagoraInputs()
{
	InputComponent->BindAction("Mahagora_Cleave", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnCleave);
	InputComponent->BindAction("Mahagora_Slash", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnSlash);
	InputComponent->BindAction("Mahagora_Dismantle", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnDismantle);
	InputComponent->BindAction("Mahagora_HandToHand", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnHandToHand);
	InputComponent->BindAction("Mahagora_Domain", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnDomain);
	InputComponent->BindAction("Mahagora_Fuga", IE_Pressed, this, &ASukunaVsMahagoraPlayerController::OnFuga);
}

void ASukunaVsMahagoraPlayerController::OnCleave()
{
	if (SukunaChar) SukunaChar->Cleave();
	if (MahagoraChar) MahagoraChar->Cleave();
}

void ASukunaVsMahagoraPlayerController::OnSlash()
{
	if (SukunaChar) SukunaChar->Slash();
	if (MahagoraChar) MahagoraChar->Slash();
}

void ASukunaVsMahagoraPlayerController::OnDismantle()
{
	if (SukunaChar) SukunaChar->Dismantle();
	if (MahagoraChar) MahagoraChar->Dismantle();
}

void ASukunaVsMahagoraPlayerController::OnHandToHand()
{
	if (SukunaChar) SukunaChar->HandToHand();
	if (MahagoraChar) MahagoraChar->HandToHand();
}

void ASukunaVsMahagoraPlayerController::OnDomain()
{
	if (SukunaChar) SukunaChar->DomainExpansion_MalevolentShrine();
	if (MahagoraChar) MahagoraChar->DomainExpansion();
}

void ASukunaVsMahagoraPlayerController::OnFuga()
{
	if (SukunaChar) SukunaChar->Fuga();
	if (MahagoraChar) MahagoraChar->Fuga();
}
