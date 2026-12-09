LD_FLAGS=-Wl,-rpath,/opt/packages/amd-fftw/lib -L/opt/packages/aocl/lib
INCLUDE_FLAGS=-I/opt/packages/amd-fftw/include -I/opt/packages/aocl/include
OPT_FLAGS=-O2 -g -march=native -fopenmp -fno-omit-frame-pointer

all:
	gfortran $(OPT_FLAGS) -c parameters.f90
	gfortran $(OPT_FLAGS) $(INCLUDE_FLAGS) -c fft.f90
	gfortran $(OPT_FLAGS) -c hamiltonian.f90
	gfortran $(OPT_FLAGS) -c dftoy.f90
	gfortran $(OPT_FLAGS) -o dftoy dftoy.o hamiltonian.o parameters.o $(LD_FLAGS) -laocl -lfftw3

clean:
	rm *.mod *.o dftoy

run:
	./dftoy
