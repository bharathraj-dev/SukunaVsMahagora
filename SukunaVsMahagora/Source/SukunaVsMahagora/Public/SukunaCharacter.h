#pragma once

#include "CoreMinimal.h"
#include "SukunaVsMahagoraCharacter.h"
#include "SukunaCharacter.generated.h"

UCLASS()
class SUKUNAVSMAGORA_API ASukunaCharacter : public ASukunaVsMahagoraCharacter
{
	GENERATED_BODY()

public:
	ASukunaCharacter();

protected:
	virtual void BeginPlay() override;
	virtual void OnDomainActivate() override;
	virtual void OnFugaActivate() override;

public:
	UFUNCTION(BlueprintCallable, Category = "Sukuna|Attacks")
	void Cleave();

	UFUNCTION(BlueprintCallable, Category = "Sukuna|Attacks")
	void Slash();

	UFUNCTION(BlueprintCallable, Category = "Sukuna|Attacks")
	void Dismantle();

	UFUNCTION(BlueprintCallable, Category = "Sukuna|Attacks")
	void HandToHand();

	UFUNCTION(BlueprintCallable, Category = "Sukuna|Domain")
	void DomainExpansion_MalevolentShrine();

	UFUNCTION(BlueprintCallable, Category = "Sukuna|Movement")
	void Fuga();

private:
	UPROPERTY(EditDefaultsOnly, Category = "Sukuna|Attacks")
	TSoftObjectPtr<class UAnimMontage> CleaveMontage;

	UPROPERTY(EditDefaultsOnly, Category = "Sukuna|Attacks")
	TSoftObjectPtr<class UAnimMontage> SlashMontage;

	UPROPERTY(EditDefaultsOnly, Category = "Sukuna|Attacks")
	TSoftObjectPtr<class UAnimMontage> DismantleMontage;

	UPROPERTY(EditDefaultsOnly, Category = "Sukuna|Attacks")
	TSoftObjectPtr<class UAnimMontage> HandToHandMontage;

	UPROPERTY(EditDefaultsOnly, Category = "Sukuna|Domain")
	TSoftObjectPtr<class UParticleSystem> DomainVFX;

	UPROPERTY(EditDefaultsOnly, Category = "Sukuna|Fuga")
	TSoftObjectPtr<class UParticleSystem> FugaVFX;
};
