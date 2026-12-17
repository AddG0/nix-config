# Folds the PlayerData.dat in $other into the one in $base: base keeps its settings, level stats keep the best of each and add play counts, totals add up.
def statKey: "\(.levelId)|\(.difficulty)|\(.beatmapCharacteristicName)";

def mergeStats($a; $b):
  $a + {
    highScore: ([$a.highScore, $b.highScore] | max),
    maxCombo: ([$a.maxCombo, $b.maxCombo] | max),
    maxRank: ([$a.maxRank, $b.maxRank] | max),
    fullCombo: ($a.fullCombo or $b.fullCombo),
    validScore: ($a.validScore or $b.validScore),
    playCount: ($a.playCount + $b.playCount)
  };

def mergeLevels($a; $b):
  ($b | map({key: statKey, value: .}) | from_entries) as $byKey
  | ($a | map(statKey)) as $aKeys
  | ($a | map(. as $s | if $byKey[$s | statKey] then mergeStats($s; $byKey[$s | statKey]) else $s end))
    + ($b | map(select((statKey) as $k | $aKeys | index($k) | not)));

def sumOverall($a; $b):
  reduce ($a + $b | keys_unsorted[]) as $mode ({};
    .[$mode] = (($a[$mode] // {}) as $x | ($b[$mode] // {}) as $y
      | reduce ($x + $y | keys_unsorted[]) as $k ({}; .[$k] = (($x[$k] // 0) + ($y[$k] // 0)))));

$base[0] as $base | $other[0] as $other
| $base.localPlayers[0] as $a | $other.localPlayers[0] as $b
| $base
| .localPlayers[0] = ($a + {
    levelsStatsData: mergeLevels($a.levelsStatsData // []; $b.levelsStatsData // []),
    playerAllOverallStatsData: sumOverall($a.playerAllOverallStatsData // {}; $b.playerAllOverallStatsData // {}),
    favoritesLevelIds: (($a.favoritesLevelIds // []) + ($b.favoritesLevelIds // []) | unique),
    showedMissionHelpIds: (($a.showedMissionHelpIds // []) + ($b.showedMissionHelpIds // []) | unique),
    missionsStatsData: (($a.missionsStatsData // []) + ($b.missionsStatsData // [])
      | group_by(.missionId) | map(.[0] + {cleared: (map(.cleared) | any)}))
  })
