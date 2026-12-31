#include <reg51.h>

sbit LED = P1^0;

void delay_500ms(void)
{
	unsigned char count;
	TMOD = 0x01;
	for (count = 0; count < 10; ++count)
	{
		TH0 = 0x3C;
		TL0 = 0xB0;
		TF0 = 0;
		TR0 = 1;
		while (!TF0) { }
		TR0 = 0;
	}
}

void main(void)
{
	while (1)
	{
		LED = 1;
		delay_500ms();
		LED = 0;
		delay_500ms();
	}
}
