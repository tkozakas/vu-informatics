#ifndef MAIN_C_CREATEPAGE_H
#define MAIN_C_CREATEPAGE_H

#include "constants.h"
#include "operations.h"
#include "randomPage.h"

void constructCode(char *page, char *code);

void configurePage();

void getTemplate(FILE *page);

void getTitle(FILE *page);

void getCss(FILE *page);

void getBody(FILE *page, FILE *code);


#endif //MAIN_C_CREATEPAGE_H
