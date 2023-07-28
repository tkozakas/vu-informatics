#ifndef MAIN_C_OPERATIONS_H
#define MAIN_C_OPERATIONS_H

#include <stdio.h>
#include <stdlib.h>
#include <stdbool.h>
#include <string.h>
#include <time.h>
#include <ctype.h>

extern char *tempFiles[50];
__attribute__((unused)) extern int tempFileCount;
extern int trashFilesCounter;

int randNumber(int upper, int lower);

void deleteTempFiles();

void clearFile(char *file);

void getInput(char *request, char input[]);

void removeSpaces(char *s);

#endif //MAIN_C_OPERATIONS_H
