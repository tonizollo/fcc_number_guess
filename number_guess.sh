#!/bin/bash
PSQL="psql --username=freecodecamp --dbname=number_guess -t --no-align -c"
# Update database record fora player after a game
UPDATE_PLAYER_RECORD() {
  # $1 = username
  # $2 = guess count
  #echo "Updating database for $1, guesses taken: $2"
  # Update database record for games played
  GET_GAMES_PLAYED=$($PSQL "SELECT games_played FROM games WHERE username='$1';")
  (( GET_GAMES_PLAYED++ ))
  INCREMENT_GAMES_PLAYED=$($PSQL "UPDATE games SET games_played=$GET_GAMES_PLAYED WHERE username='$1';")

  # Update database record for best moves if achieved # of moves is lower than db value
  GET_BEST_GAME=$($PSQL "SELECT best_game FROM games WHERE username='$1';")
  # If db value is null or larger than moves taken ($2), store $2 as the new value
  if [[ -z $GET_BEST_GAME || $GET_BEST_GAME -gt $2 ]]
  then
    #echo "new best game of $2 - prev was $GET_BEST_GAME"
    UPDATE_BEST_GAME=$($PSQL "UPDATE games SET best_game=$2 WHERE username='$1';")
  fi
}
# Guessing game function
PLAY_GUESSING_GAME() {
  echo "Guess the secret number between 1 and 1000:"
  GUESS_COUNT=0
  until [[ $GUESS -eq $NUMBER_TO_GUESS ]]; 
  do
    read GUESS
    # Check for non-integer value
    if ! [[ $GUESS =~ ^[0-9]+$ ]]
    then
      echo "That is not an integer, guess again:"
      GUESS=1001 # avoid error in condition check
    else
      # Increment number of guesses
      (( GUESS_COUNT++ ))
      # Check if guess is correct
      if [[ $GUESS -eq $NUMBER_TO_GUESS ]]
      then
        # Print success message
        echo "You guessed it in $GUESS_COUNT tries. The secret number was $NUMBER_TO_GUESS. Nice job!"
      elif [[ $GUESS -gt $NUMBER_TO_GUESS ]]
      then
        echo "It's lower than that, guess again:"
      else
       echo "It's higher than that, guess again:"
      fi
    fi
  done
  #
  # Update database record for a player after a game
  UPDATE_PLAYER_RECORD $USERNAME $GUESS_COUNT

}
# Generate a random number between 1 and 1000
NUMBER_TO_GUESS=$(( $RANDOM % 1000 + 1 ))
#echo "Number to guess is $NUMBER_TO_GUESS"
#
# Prompt the user for a username with Enter your username:, and take a username as input. 
echo "Enter your username:"
read USERNAME
#
# Your database should allow usernames that are 22 characters (check length of input, exit if too long)
USERNAME_LENGTH=${#USERNAME}
if [[ $USERNAME_LENGTH -gt 22 ]]
then
  echo "** ERROR: Username entered is too long - must be no more than 22 characters"
else
  #
  # See if user exists
  USERNAME_RECORD=$($PSQL "SELECT * FROM games WHERE username='$USERNAME';")
  # If user is new, add them to the database and print a welcome message
  if [[ -z $USERNAME_RECORD ]]
  then
    ENTER_NAME_RESULT=$($PSQL "INSERT INTO games(username) VALUES('$USERNAME');")
    echo "Welcome, $USERNAME! It looks like this is your first time here."
    PLAY_GUESSING_GAME
  else
    # Returning user - get db summary and print greeting
    echo $USERNAME_RECORD | sed 's/|/ /g' | while read USERNAME GAMES_PLAYED BEST_GAME
    do
      echo "Welcome back, $USERNAME! You have played $GAMES_PLAYED games, and your best game took $BEST_GAME guesses."
    done
    PLAY_GUESSING_GAME
  fi
fi