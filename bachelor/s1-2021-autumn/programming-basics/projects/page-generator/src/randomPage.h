#ifndef MAIN_C_RANDOMPAGE_H
#define MAIN_C_RANDOMPAGE_H

#include "operations.h"
#include "constants.h"
#include "createPage.h"

void randPage(char *page, char *code, int r);

void randHeader(FILE *code, FILE *randomText);

void randParagraph(FILE *code, FILE *randomText);

void randPictures(FILE *code);

void randLink(FILE *code, FILE *randomText);

void randStyle();

void randMenu(FILE *code, FILE *randomText);

#endif //MAIN_C_RANDOMPAGE_H
