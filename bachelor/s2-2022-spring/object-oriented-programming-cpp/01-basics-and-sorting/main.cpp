#include <iostream>
#include <vector>
#include <string>

const int MAX_SIZE = 100; // maximum array size

void bubbleSortArray(int array[], int size) // BubbleSort for integer array
{
    for (int i = 0; i < size - 1; i++)
    {
        for (int j = i + 1; j < size; j++)
        {
            if (array[i] > array[j])
            {
                int temp = array[i];
                array[i] = array[j];
                array[j] = temp;
            }
        }
    }
}

void bubbleSortInt(std::vector<int> &array) // BubbleSort for integer vector
{
    for (int i = 0; i < array.size(); i++)
    {
        for (int j = i + 1; j < array.size(); j++)
        {
            if (array[i] > array[j])
            {
                int temp = array[i];
                array[i] = array[j];
                array[j] = temp;
            }
        }
    }
}

void bubbleSortString(std::vector<std::string> &array) // BubbleSort for string vector
{
    for (int i = 0; i < array.size(); i++)
    {
        for (int j = i + 1; j < array.size(); j++)
        {
            if (array[i] > array[j])
            {
                std::string temp = array[i];
                array[i] = array[j];
                array[j] = temp;
            }
        }
    }
}

int main()
{
    // 2 uzd
    int array[MAX_SIZE];
    int size = 0, input = 1;

    while (input)
    {
        std::cout << "Input:";
        std::cin >> input;
        if (input != 0)
        {
            array[size++] = input;
        }
    }
    // 3 uzd
    bubbleSortArray(array, size);

    for (int x = 0; x < size; x++)
    {
        std::cout << array[x] << " ";
    }


//    // 4 uzd


//    // 5 uzd

    return 0;
}
