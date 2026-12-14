#include "StoryGameMode.h"
#include "SukunaVsMahagoraCharacter.h"

AStoryGameMode::AStoryGameMode()
{
	PrimaryActorTick.bCanEverTick = false;
}

void AStoryGameMode::BeginPlay()
{
	Super::BeginPlay();
	ChapterCompleted.Init(false, TotalChapters);
	CurrentChapter = 0;
	bStoryComplete = false;
}

void AStoryGameMode::StartStoryChapter(int32 ChapterIndex)
{
	if (ChapterIndex < 0 || ChapterIndex >= TotalChapters)
	{
		return;
	}

	CurrentChapter = ChapterIndex;
}

void AStoryGameMode::EndStoryChapter(bool bPlayerWon)
{
	if (CurrentChapter < 0 || CurrentChapter >= TotalChapters)
	{
		return;
	}

	if (bPlayerWon)
	{
		ChapterCompleted[CurrentChapter] = true;
		CurrentChapter++;

		if (CurrentChapter >= TotalChapters)
		{
			bStoryComplete = true;
		}
	}
}

int32 AStoryGameMode::GetCurrentChapter() const
{
	return CurrentChapter;
}

bool AStoryGameMode::IsStoryComplete() const
{
	return bStoryComplete;
}

void AStoryGameMode::EnableSukunaAttackOptions(bool bEnable)
{
	bSukunaAttackOptionsEnabled = bEnable;
}

void AStoryGameMode::SetActiveCharacter(ASukunaVsMahagoraCharacter* Character)
{
	ActiveCharacter = Character;
}
