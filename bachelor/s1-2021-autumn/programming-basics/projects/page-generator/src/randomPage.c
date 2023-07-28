#include "randomPage.h"

void randHeader(FILE *code, FILE *randomText) {
    char heading[MAX_TEXT_SIZE];
    char *position[3] = {"center", "right", "left"};
    int format;
    int pos;

    format = randNumber(6, 1); // randomize format
    pos = randNumber(2, 0); // randomize position

    fgets(heading, randNumber(30, 10), randomText); // get heading from text file
    fprintf(code, "<h%d><%s> %s </%s></h%d>\n", format, position[pos], heading, position[pos], format);
}

void randParagraph(FILE *code, FILE *randomText) {
    char paragraph[MAX_TEXT_SIZE];
    char *position[3] = {"center", "right", "left"};
    int lineCount;
    int pos;
    int count;
    int counter;

    count = randNumber(10, 3); // count of paragraph
    pos = randNumber(2, 0); // position of the paragraph (randomised only once)

    for (int i = 0; i < count; i++) {
        lineCount = randNumber(4, 1); // randomise line count
        counter = 0; // counter of lines

        fprintf(code, "<p class = \"paragraph\"><%s>", position[pos]); // open paragraph
        while ((fgets(paragraph, sizeof(paragraph), randomText)) && (lineCount != counter)) {
            fprintf(code, "%s\n", paragraph);
            counter++;
        }
        fprintf(code, "</%s></p>\n\n", position[pos]); // close paragraph
    }
    fprintf(code, "</body>\n");
}

void randPictures(FILE *code) {
    char *position[3] = {"center", "right", "left"};
    int picCh;
    int pos;

    picCh = randNumber(5, 1); // random choice of picture
    pos = randNumber(2, 0); // random position

    fprintf(code, "<body>\n");
    fprintf(code, "<%s><img src=\"Pictures/%d.jpg\" width=\"%d\" height=\"%d\"></%s>\n", position[pos], picCh, 400,
            300, position[pos]);
    fprintf(code, "</body>\n");
}

void randLink(FILE *code, FILE *randomText) {
    char linkName[MAX_TEXT_SIZE];
    char reference[MAX_TEXT_SIZE];
    char *position[3] = {"center", "right", "left"};
    int pos;
    int counter = 0;
    int count;

    count = randNumber(5, 1); // count of links
    pos = randNumber(2, 0); // position of links

    fgets(reference, randNumber(30, 10), randomText);
    while ((fgets(linkName, randNumber(30, 10), randomText)) && (counter < count)) {
        fprintf(code, "<a href = \"%s\"><%s> %s <%s></a>\n", reference, position[pos], linkName, position[pos]);
        counter++;
    }
}

void randStyle() {
    FILE *style = fopen("styles.css", "w");
    const char *colors[6] = {"Tomato", "DodgerBlue", "MediumSeagreen", "Black", "Orange", "LightGray"};
    const char *fonts[6] = {"Arial", "Calibri", "Helvetica", "Times new Roman", "Open Sans", "Oswald"};
    int height;
    int width;
    int fontCh;
    int colorCh;
    int size;
    int paddingTop;

    fprintf(style,
            "body{\n"
            "box-sizing: border-box;\n"
            "margin: 0;\n"
            "padding: 0;\n"
            "}\n"
    );

    colorCh = randNumber(5, 0);
    height = randNumber(100, 70);
    fprintf(style,
            ".header{\n"
            "background-color: %s;\n"
            "color: %s;\n"
            "height: %dpx;\n"
            "overflow: auto;\n"
            "}\n",
            colors[colorCh], colors[colorCh], height
    );

    width = randNumber(150, 50);
    fprintf(style,
            ".logo{\n"
            "width: %dpx;\n"
            "height: auto;\n"
            "float: left;\n"
            "}\n",
            width
    );

    size = randNumber(30, 15);
    fontCh = randNumber(5, 0);
    paddingTop = 20;
    width = randNumber(100, 50);
    fprintf(style,
            ".topmenu{\n"
            "float: left;\n"
            "width: %d%;\n"
            "list-style-type: none;\n"
            "margin: 0;\n"
            "padding: 0;\n"
            "overflow: hidden;\n"
            "background-color: %s;\n"
            "padding-top: %dpx;\n"
            "font-family: %s;\n"
            "font-size: %dpx;\n"
            "}\n",
            width, colors[colorCh], paddingTop, fonts[fontCh], size
    );

    fprintf(style,
            ".topmenu li{\n"
            "float: left;\n"
            "padding-left: 15px;\n"
            "padding-right: 15px;\n"
            "display: flex;\n"
            "}\n"
            ".topmenu li a{\n"
            "display: inline-block;\n"
            "color: white;\n"
            "text-align: center;\n"
            "padding: 14px 16px;\n"
            "text-decoration: none;\n"
            "}\n"
            ".topmenu li a:hover{\n"
            "text-decoration: underline;\n"
            "}\n"
    );

    size = randNumber(20, 13);
    fontCh = randNumber(5, 0);
    fprintf(style,
            ".paragraph{\n"
            "padding: 10px;\n"
            "margin-left: 20px;\n"
            "text-align: justify;\n"
            "text-justify: inter-word;\n"
            "font-size: %dpx;\n"
            "font-family: %s;\n"
            "}\n"
            "@media screen and (max-width: 600px) {\n"
            ".logo{\n"
            "width:0px;\n"
            "height: auto;\n"
            "float: left;\n"
            "}\n"
            "}\n",
            size, fonts[fontCh]
    );


    fclose(style);
}

void randMenu(FILE *code, FILE *randomText) {
    char topMenu[MAX_TEXT_SIZE];
    int logoCh = randNumber(8, 1);
    int count = randNumber(5, 3);
    int wordSize = randNumber(12, 5);

    fprintf(code,
            "<div class=\"header\">\n"
            "<img src=\"Logos/%d.jpg\" class =\"logo\">\n"
            "<ul class=\"topmenu\">\n", logoCh);
    for (int i = 0; i < count; i++) {
        fgets(topMenu, wordSize, randomText);
        removeSpaces(topMenu);
        tempFiles[trashFilesCounter] = malloc(MAX_TEXT_SIZE);
        strcpy(tempFiles[trashFilesCounter], topMenu);
        trashFilesCounter++;

        char newCode[MAX_TEXT_SIZE] = "";
        char newPage[MAX_TEXT_SIZE] = "";

        strcat(newCode, topMenu);
        strcat(newCode, ".txt");

        strcat(newPage, topMenu);
        strcat(newPage, ".temp");

        randPage(newPage, newCode, 0);
        fprintf(code,
                "\t<li onclick = \"window.open(\'%s\', '_self');\"><a href=\"#%s\">%s</a></li>\n", newPage, topMenu,
                topMenu);
    }
    fprintf(code,
            "</ul>\n"
            "</div>\n");
}

void randPage(char *page, char *code, int r) {
    clearFile(page);

    FILE *codeFile = fopen(code, "a");
    FILE *randomText = fopen("../temp/lorum_ipsum.txt", "r+");

    if (r == 1) {
        randMenu(codeFile, randomText); // MENU
    }
    randHeader(codeFile, randomText); // HEADER
    randParagraph(codeFile, randomText); // PARAGRAPH
    randPictures(codeFile);// PICTURES
    randLink(codeFile, randomText);// LINK

    fclose(codeFile);
    fclose(randomText);
    constructCode(page, code);
}
