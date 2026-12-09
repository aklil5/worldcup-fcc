#! /bin/bash

if [[ $1 == "test" ]]
then
  PSQL="psql --username=postgres --dbname=worldcuptest -t --no-align -c"
else
  PSQL="psql --username=freecodecamp --dbname=worldcup -t --no-align -c"
fi

# Do not change code above this line. Use the PSQL variable above to query your database.
# clear old data so the script can be re-run safely
$PSQL "TRUNCATE TABLE games, teams RESTART IDENTITY" > /dev/null

declare -A SEEN
TEAM_VALUES=""
GAME_INSERTS=""

while IFS="," read YEAR ROUND WINNER OPPONENT WINNER_GOALS OPPONENT_GOALS
do
  if [[ $YEAR != "year" ]]
  then
    # collect each unique team once
    for TEAM in "$WINNER" "$OPPONENT"
    do
      if [[ -z ${SEEN[$TEAM]} ]]
      then
        SEEN[$TEAM]=1
        TEAM_VALUES+="('$TEAM'),"
      fi
    done

    # build the game insert; team ids are looked up, not hard-coded
    GAME_INSERTS+="INSERT INTO games(year, round, winner_id, opponent_id, winner_goals, opponent_goals) VALUES($YEAR, '$ROUND', (SELECT team_id FROM teams WHERE name='$WINNER'), (SELECT team_id FROM teams WHERE name='$OPPONENT'), $WINNER_GOALS, $OPPONENT_GOALS);"
  fi
done < games.csv

# one single database call, which keeps it well under the 20 second limit
$PSQL "INSERT INTO teams(name) VALUES ${TEAM_VALUES%,}; $GAME_INSERTS" > /dev/null