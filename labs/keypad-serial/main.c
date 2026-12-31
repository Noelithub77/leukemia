// Keys show on the digit and go out on the serial port.
// The push button toggles the LED through external interrupt 0.

#include <reg52.h>

sbit LED = P3^7;

// Segments A to G on P2.0 to P2.6, lit when low
unsigned char code digits[] = {
    0xC0, 0xF9, 0xA4, 0xB0, 0x99, 0x92, 0x82, 0xF8,
    0x80, 0x90, 0x88, 0x83, 0xC6, 0xA1, 0xBF, 0x89
};

unsigned char code letters[] = "123A456B789C*0#D";
unsigned char code values[] = {
    1, 2, 3, 10, 4, 5, 6, 11, 7, 8, 9, 12, 14, 0, 15, 13
};

void pressed(void) interrupt 0
{
    LED = !LED;
}

void send(unsigned char c)
{
    SBUF = c;
    while (!TI);
    TI = 0;
}

void print(char code *text)
{
    while (*text)
        send(*text++);
}

// Returns 0 to 15, or 255 when no key is down
unsigned char scan(void)
{
    unsigned char row, column;

    for (row = 0; row < 4; row++)
    {
        P1 = ~(1 << row);
        for (column = 0; column < 4; column++)
        {
            if (!(P1 & (0x10 << column)))
                return row * 4 + column;
        }
    }
    return 255;
}

void main(void)
{
    unsigned char key, last = 255;

    TMOD = 0x20;        // Timer 1, 8-bit reload
    TH1 = 0xFD;         // 9600 baud at 11.0592 MHz
    SCON = 0x50;
    TR1 = 1;
    IT0 = 1;
    EX0 = 1;
    EA = 1;

    print("Ready: ");
    while (1)
    {
        key = scan();
        if (key != last && key != 255)
        {
            P2 = digits[values[key]];
            send(letters[key]);
        }
        last = key;
    }
}
