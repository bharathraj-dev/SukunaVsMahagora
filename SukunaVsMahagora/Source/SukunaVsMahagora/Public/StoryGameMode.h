#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "CombatTypes.h"
#include "StoryGameMode.generated.h"

UCLASS()
class SUKUNAVSMAGORA_API AStoryGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	AStoryGameMode();

	UFUNCTION(BlueprintCallable, Category = "Story")
	void StartStoryChapter(int32 ChapterIndex);

	UFUNCTION(BlueprintCallable, Category = "Story")
	void EndStoryChapter(bool bPlayerWon);

	UFUNCTION(BlueprintCallable, Category = "Story")
	int32 GetCurrentChapter() const;

	UFUNCTION(BlueprintCallable, Category = "Story")
	bool IsStoryComplete() const;

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void EnableSukunaAttackOptions(bool bEnable);

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void SetActiveCharacter(ASukunaVsMahagoraCharacter* Character);

protected:
	virtual void BeginPlay() override;

private:
	UPROPERTY()
	int32 CurrentChapter = 0;

	UPROPERTY()
	bool bStoryComplete = false;

	UPROPERTY()
	TArray<bool> ChapterCompleted;

	UPROPERTY()
	ASukunaVsMahagoraCharacter* ActiveCharacter = nullptr;

	UPROPERTY()
	bool bSukunaAttackOptionsEnabled = true;

	UPROPERTY(EditDefaultsOnly, Category = "Story")
	int32 TotalChapters = 5;
};
