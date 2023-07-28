#include "operations.h"
#include "constants.h"

char *tempFiles[50] = {""};
__attribute__((unused)) int tempFileCount = 50;
int trashFilesCounter = 0;

int randNumber(int upper, int lower) {
    return (rand() % (upper - lower + 1)) + lower;
}

void deleteTempFiles() {
    char txtFile[MAX_TEXT_SIZE] = "";
    char htmlFile[MAX_TEXT_SIZE] = "";

    for (int i = 0; i < trashFilesCounter; i++) {
        strcpy(txtFile, tempFiles[i]);
        strcat(txtFile, ".txt");

        strcpy(htmlFile, tempFiles[i]);
        strcat(htmlFile, ".temp");

        remove(htmlFile);
        remove(txtFile);
    }
}

void clearFile(char *file) {
    FILE *code = fopen(file, "w"); // clear text file
    fclose(code);
}

void getInput(char *request, char input[]) {
    printf("%s", request);
    fscanf(stdin, " "); // Skip whitespace, if any
    fgets(input, MAX_TEXT_SIZE, stdin);
    input[strcspn(input, "\n")] = 0; // removes "\n" from string
}

void removeSpaces(char *s) {
    for (int i = 0; i < strlen(s); i++) {
        if (s[i] == ' ') {
            s[i] = '_';
        }
    }
}
