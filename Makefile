TARGET = snake.bin

default: run

build: clean $(TARGET)

$(TARGET): snake.s
	fasm snake.s $@

run: $(TARGET)
	qemu-system-i386 -drive format=raw,file=$(TARGET) -display sdl

clean:
	rm $(TARGET)

