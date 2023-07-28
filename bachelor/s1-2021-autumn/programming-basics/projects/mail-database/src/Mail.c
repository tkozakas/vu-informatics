#include <malloc.h>
#include "Mail.h"

Mail *mail_init(char sender[], char receiver[], char name[], char text[]) {
    Mail *mail = (Mail *) malloc(sizeof(Mail));
    mail->sender = sender;
    mail->receiver = receiver;
    mail->sender = sender;
    mail->name = name;
    mail->text = text;
    return mail;
}
