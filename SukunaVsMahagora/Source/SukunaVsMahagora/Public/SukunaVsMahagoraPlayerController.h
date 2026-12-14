#pragma once

#include "CoreMinimal.h"
#include "GameFramework/PlayerController.h"
#include "CombatTypes.h"
#include "SukunaVsMahagoraPlayerController.generated.h"

class ASukunaCharacter;
class AMahagoraCharacter;

UCLASS()
class SUKUNAVSMAGORA_API ASukunaVsMahagoraPlayerController : public APlayerController
{
	GENERATED_BODY()

public:
	ASukunaVsMahagoraPlayerController();

protected:
	virtual void BeginPlay() override;
	virtual void SetupInputComponent() override;

private:
	UPROPERTY()
	ASukunaCharacter* SukunaChar = nullptr;

	UPROPERTY()
	AMahagoraCharacter* MahagoraChar = nullptr;

	UFUNCTION()
	void OnCleave();

	UFUNCTION()
	void OnSlash();

	UFUNCTION()
	void OnDismantle();

	UFUNCTION()
	void OnHandToHand();

	UFUNCTION()
	void OnDomain();

	UFUNCTION()
	void OnFuga();

	void BindSukunaInputs();
	void BindMahagoraInputs();
};
