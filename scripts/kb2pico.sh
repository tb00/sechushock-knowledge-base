#!/bin/sh
clear

RED=$'\e[1;31m'
GRN=$'\e[1;32m'
MAG=$'\e[1;35m'
END=$'\e[0m'

printf $MAG"#################################################################################\n"$END
printf $MAG"#$END %s     $MAG#\n$END" $GRN"KB2Pico, a tool to convert Github repository content to Pico CMS content."$END
printf $MAG"#$END                                                                               $MAG#\n$END"
printf $MAG"# Author:$END %s $MAG#\n$END" $GRN"Tamas Bures <tamas.bures@hu.ibm.com>, Adam Bulla <Adam.Bulla@ibm.com>"$END
printf $MAG"# Version:$END %s (%s)                                                   $MAG#\n$END" $GRN"1.0.0"$END $RED"2019-04-10"$END
printf $MAG"#################################################################################\n\n"$END

# Checking arguments
if [ "$#" -ne 2 ]
then
	printf "$RED%s$END\n\n" "Invalid number of arguments, please specify the work directory as first argument, and the output directory as a second argument!"
	exit
else
	GITDIR="$1"
	PICODIR="$2"
fi

read -p "Are you ready to start the conversion? (Y or y): " -n 1 -r
echo 
if [[ $REPLY =~ ^[Yy]$ ]]
then
	printf "$GRN%s$END: Checking directories...\n\n" "Task 1"
	printf "\t\t [ %s ] \n" "$MAG$GITDIR$END"
	if [ ! -d "$GITDIR" ]; then
  		printf "\t\t\t$GRN%s$END\n" "Directory does not exists, creating"
  		mkdir -p $GITDIR
  	else
  		printf "\t\t\t>$RED%s$END\n" "Directory already exists, skip"
	fi

	printf "\t\t [ %s ] \n" "$MAG$PICODIR$END"
	if [ ! -d "$PICODIR" ]; then
  		printf "\t\t\t$GRN%s$END\n" "Directory does not exists, creating"
  		mkdir -p $PICODIR
  	else
  		printf "\t\t\t>$RED%s$END\n" "Directory already exists, skip"
	fi
	printf "\n$GRN%s$END: Checking directories: [ $GRN%s$END ]\n\n" "Task 1" "DONE"
	
	printf "$GRN%s$END: Cloning GIT repository...\n\n" "Task 2"
	
	cd $GITDIR
	git clone git@github.ibm.com:sechushock/kb.git
	
	if [ $? != 0  ]
	then
		printf "\n\t\t> $RED%s$END\n\n" "Destination path 'kb' already exists and is not an empty directory."
		exit
	fi

	printf "\n$GRN%s$END: Cloning GIT repository: [ $GRN%s$END ]\n\n" "Task 2" "DONE"

	printf "$GRN%s$END: Invoking transformation tool...\n\n" "Task 3"
	python kb2pico.py
	printf "\n$GRN%s$END: Invoking transformation tool: [ $GRN%s$END ]\n\n" "Task 3" "DONE"	

else
	printf "\n%s\n\n" "We understand you are afraid. Come back when the force is with you! Bye!"
fi
