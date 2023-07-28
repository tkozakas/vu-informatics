#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "Vector.h"
#include "Mail.h"

void saveFile(Vector *vector) {
    FILE *pFile;
    pFile = fopen("data.txt", "w");
    if (pFile == NULL) {
        fprintf(stderr, "\nError opening src\n\n");
        exit(1);
    }
    Mail **allItems = vector->mail;
    while (*allItems != NULL) {
        Mail *mail = *allItems;
        fprintf(pFile, "%s\n%s\n%s\n%s\n", mail->sender, mail->receiver, mail->name, mail->text);
        allItems++;
    }

    fclose(pFile);
}

void printAllMails(Vector *vector) {
    for (int i = 0; i < vector->total; i++) {
        Mail *mail = vector->mail[i];
        printf("%s\n%s\n%s\n%s\n", mail->sender, mail->name, mail->receiver, mail->text);
    }
}

void addNewMail(Vector *vector) {
    char *sender = (char *) malloc(228 * sizeof(char));
    char *receiver = (char *) malloc(322 * sizeof(char));
    char *name = (char *) malloc(147 * sizeof(char));
    char *text = (char *) malloc(1337 * sizeof(char));

    printf("Enter sender e-src address:\n");
    scanf("%s", sender);
    printf("Enter receiver e-src address:\n");
    scanf("%s", receiver);
    printf("Enter letter's name:\n");
    scanf("%s", name);
    printf("Enter letter's text:\n");
    scanf("%s", text);
    printf("Letter saved successfully.\n");
    Mail *mail = mail_init(sender, receiver, name, text);
    vector_add(vector, mail);
    saveFile(vector);
}

char *readLine(FILE *pFile) {
    char *buffer = (char *) malloc(255);
    if (fgets(buffer, 255, pFile) != NULL) {
        buffer[strcspn(buffer, "\n")] = 0;
        return buffer;
    } else {
        return NULL;
    }
}

int lineCount() {
    FILE *pFile = fopen("data.txt", "r");
    char c;
    int lineCount = 0;
    while (!feof(pFile)) {
        c = fgetc(pFile);
        if (c == '\n') {
            lineCount++;
        }
    }
    fclose(pFile);
    return lineCount;
}

void readFile(Vector *vector) {
    FILE *pFile;
    pFile = fopen("data.txt", "r");
    if (pFile == NULL) {
        fprintf(stderr, "\nError opening file\n\n");
        exit(1);
    }

    for (int i = 0; i < lineCount() / 4; i++) {
        Mail *mail = (Mail *) malloc(sizeof(Mail));
        mail->sender = readLine(pFile);
        mail->name = readLine(pFile);
        mail->receiver = readLine(pFile);
        mail->text = readLine(pFile);
        vector_add(vector, mail);
    }

    fclose(pFile);
}

int main() {
    Vector vector;
    vector_init(&vector);

    readFile(&vector);

    printf("\nWelcome to El. laisku tvarkytojas v69\n");
    while (1) {
        int input = 1;
        printf("Make a choice:\n"
               "[1] New letter\n"
               "[2] Edit existing letters\n"
               "[3] Exit\n");

        // TODO: get input from a user here

        switch (input) {
            case 1:
                addNewMail(&vector);
                break;
            case 2:
                printf("implement me brother\n");
                break;
            case 3:
                return 0;
                break;
        }
    }
}
