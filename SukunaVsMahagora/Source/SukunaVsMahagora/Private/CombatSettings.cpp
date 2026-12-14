#include "CombatTypes.h"

UCombatSettings* UCombatSettings::Get()
{
	return Cast<UCombatSettings>(UCombatSettings::StaticClass()->GetDefaultObject());
}
