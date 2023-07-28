#include "createPage.h"

void getTemplate(FILE *page)
{
    fprintf(page,
            "<!DOCTYPE temp>\n"
            "<temp lang = \"en\">\n"
            "<head>\n"
            "\t<meta charset=\"UTF-8\">\n"
            "\t<meta http-equiv=\"X-UA-Compatible\" content=\"IE=edge\">\n"
            "\t<meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n"
            // <- css code here
            // <--- code code here
    );
}

void getTitle(FILE *page) {
    fprintf(page,
            "<title>"
            "%s"
            "</title>\n", "impensa.studio"); // add title
}

void getCss(FILE *page) {
    fprintf(page,
            "<link rel = \"stylesheet\" type=\"text/css\" href = \"styles.css\">\n"
            "</head>\n"
            "<body>\n");
}

void getBody(FILE *page, FILE *code) {
    char line[MAX_TEXT_SIZE];
    while (fgets(line, sizeof(line), code) != NULL) // read file and append code in body
    {
        fprintf(page, "%s", line);
    }

}

void constructCode(char *page, char *code) {
    FILE *codeFile = fopen(code, "r");
    FILE *pageFile = fopen(page, "a");

    clearFile(page);

    getTemplate(pageFile);
    getTitle(pageFile);
    getCss(pageFile);
    getBody(pageFile, codeFile);

    fprintf(pageFile, "</body>\n</temp>\n");
    fclose(codeFile);
    fclose(pageFile);
}

void configurePage()
{
    char position[MAX_TEXT_SIZE];
    char width[MAX_TEXT_SIZE];
    char height[MAX_TEXT_SIZE];
    char format[MAX_TEXT_SIZE];
    char heading[MAX_TEXT_SIZE];
    char paragraph[MAX_TEXT_SIZE];
    char linkName[MAX_TEXT_SIZE];
    char reference[MAX_TEXT_SIZE];
    char topMenu[MAX_TEXT_SIZE];
    int ch;
    int choice;
    int count;

    bool stop = false;
    while (!stop) {
        constructCode("Page.temp", "code.txt");
        FILE *code = fopen("code.txt", "a");

        printf(
                "=========================\n"
                "1. Add a Heading\n"
                "2. Add a Menu\n"
                "3. Add Paragraph\n"
                "4. Add a Link\n"
                "5. Add a Picture\n"
                "6. Clear Page\n"
                "0. Exit.\n"
                "=========================\n"
                "Choice:"
        );
        scanf("%d", &ch);
        system("cls");
        switch (ch) {
            case 1:
                getInput("Heading:", heading);
                getInput("Format (1-6):", format);
                getInput("Position (center, left, right):", position);
                fprintf(code, "<h%s><%s> %s </%s></h%s>\n", format, position, heading, position, format);
                break;
            case 2:
                printf("Type logo number from 1-8: ");
                scanf("%d", &choice);
                printf("Menu word count:");
                scanf("%d", &count);
                fprintf(code,
                        "<div class=\"header\">\n"
                        "<img src=\"Logos/%d.jpg\" class =\"logo\">\n"
                        "<ul class=\"topmenu\">\n", choice);
                for (int i = 0; i < count; i++) {
                    getInput("Input a menu word:", topMenu);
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
                            "\t<li onclick = \"window.open(\'%s\', '_self');\"><a href=\"#%s\">%s</a></li>\n", newPage,
                            topMenu, topMenu);
                }
                fprintf(code,
                        "</ul>\n"
                        "</div>\n");
                break;
            case 3:
                getInput("Paragraph:", paragraph);
                getInput("Position (center, left, right):", position);
                fprintf(code, "<p class = \"paragraph\"><%s> %s </%s></p>\n", position, paragraph, position);
                break;
            case 4:
                getInput("Link name:", linkName);
                getInput("Link reference:", reference);
                fprintf(code, "<a href = \"%s\"> %s </a>\n", reference, linkName);
                break;
            case 5:
                printf("Type picture number from 1-6:");
                scanf("%d", &choice);

                getInput("Width:", width);
                getInput("Height:", height);

                fprintf(code, "<img src=\"Pictures/%d.jpg\" width=\"%s\" height=\"%s\">", choice, width,
                        height);
                break;
            case 6:
                clearFile("Code.txt");
                constructCode("Page.temp", "code.txt");
                deleteTempFiles();
                break;
            case 0:
                stop = true;
                break;
            default:
                printf("Wrong input.\n");
                break;
        }
        fclose(code);
    }
}
