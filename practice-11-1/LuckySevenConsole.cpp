#include <cstdlib>
#include <ctime>
#include <iostream>

int main() {
    std::srand(static_cast<unsigned int>(std::time(0)));

    char playAgain = 'n';
    do {
        const int num1 = std::rand() % 10;
        const int num2 = std::rand() % 10;
        const int num3 = std::rand() % 10;

        std::cout << "Numbers: " << num1 << ", " << num2 << ", " << num3 << '\n';

        if (num1 == 7 || num2 == 7 || num3 == 7) {
            std::cout << "You win!\n";
        } else {
            std::cout << "You lose.\n";
        }

        std::cout << "Play again? (y/n): ";
        std::cin >> playAgain;
    } while (playAgain == 'y' || playAgain == 'Y');

    return 0;
}
