#pragma once

typedef struct Mail {
    char *sender;
    char *receiver;
    char *name;
    char *text;
} Mail;

Mail *mail_init(char[], char[], char[], char[]);
