#pragma once

#include "CoreMinimal.h"
#include "SukunaVsMahagoraCharacter.h"
#include "MahagoraCharacter.generated.h"

UCLASS()
class SUKUNAVSMAGORA_API AMahagoraCharacter : public ASukunaVsMahagoraCharacter
{
	GENERATED_BODY()

public:
	AMahagoraCharacter();

protected:
	virtual void BeginPlay() override;
	virtual void OnDomainActivate() override;
	virtual void OnFugaActivate() override;

public:
	UFUNCTION(BlueprintCallable, Category = "Mahagora|Attacks")
	void Cleave();

	UFUNCTION(BlueprintCallable, Category = "Mahagora|Attacks")
	void Slash();

	UFUNCTION(BlueprintCallable, Category = "Mahagora|Attacks")
	void Dismantle();

	UFUNCTION(BlueprintCallable, Category = "Mahagora|Attacks")
	void HandToHand();

	UFUNCTION(BlueprintCallable, Category = "Mahagora|Domain")
	void DomainExpansion();

	UFUNCTION(BlueprintCallable, Category = "Mahagora|Movement")
	void Fuga();

private:
	UPROPERTY(EditDefaultsOnly, Category = "Mahagora|Attacks")
	TSoftObjectPtr<class UAnimMontage> CleaveMontage;

	UPROPERTY(EditDefaultsOnly, Category = "Mahagora|Attacks")
	TSoftObjectPtr<class UAnimMontage> SlashMontage;

	UPROPERTY(EditDefaultsOnly, Category = "Mahagora|Attacks")
	TSoftObjectPtr<class UAnimMontage> DismantleMontage;

	UPROPERTY(EditDefaultsOnly, Category = "Mahagora|Attacks")
	TSoftObjectPtr<class UAnimMontage> HandToHandMontage;

	UPROPERTY(EditDefaultsOnly, Category = "Mahagora|Domain")
	TSoftObjectPtr<class UParticleSystem> DomainVFX;

	UPROPERTY(EditDefaultsOnly, Category = "Mahagora|Fuga")
	TSoftObjectPtr<class UParticleSystem> FugaVFX;
};
