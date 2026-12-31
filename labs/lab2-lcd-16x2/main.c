// 16x2 LCD in 8-bit mode: P2 = D0-D7, P3.2 = RS, P3.3 = RW, P3.4 = E

#include <reg51.h>

#define LCD P2
sbit RS = P3^2;
sbit RW = P3^3;
sbit E  = P3^4;

// Timer 0 counts 1000 machine cycles, which is 1 ms at 12 MHz
void delay_ms(unsigned int ms)
{
	while (ms--)
	{
		TH0 = 0xFC;
		TL0 = 0x18;
		TF0 = 0;
		TR0 = 1;
		while (!TF0);
		TR0 = 0;
	}
}

void send(unsigned char value, unsigned char is_data)
{
	LCD = value;
	RS = is_data;
	RW = 0;
	E = 1;
	delay_ms(1);
	E = 0;
	delay_ms(2);
}

void print(char code *text)
{
	while (*text)
		send(*text++, 1);
}

void main(void)
{
	TMOD = 0x01;
	send(0x38, 0);  // 8-bit bus, 2 lines
	send(0x0E, 0);  // Display on, cursor on
	send(0x01, 0);  // Clear
	send(0x80, 0);  // Line 1
	print("Hello, 8051!");
	send(0xC0, 0);  // Line 2
	print("Embedded Systems");
	while (1);
}
