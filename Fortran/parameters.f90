module parameters

  implicit none

  !TODO radius (cutoff_e) & grid size
  type :: dftoy_params
    integer :: num_wavevectors
    integer :: num_plane_waves
    integer :: num_states
    integer :: num_nl_states
    integer :: total_grid_size
    !Control solver iterations and convergence short-circuit to standardise profiling runs.
    integer :: max_iter = 4000
    logical :: allow_convergence = .true.
    
    logical :: params_set = .false.
  end type

  type :: dftoy_options
    integer :: wavevectors
    integer :: states
    integer :: bands
    integer :: nl_states
    logical :: debug
    logical :: help
    logical :: usage
    logical :: version
  end type

  integer, parameter :: dp = selected_real_kind(15,300)
  integer, parameter :: cmplx_0 = cmplx(0.0_dp, 0.0_dp, dp)
  type(dftoy_params) :: params
  type(dftoy_options) :: options

  contains

    subroutine set_default_config()
      params%num_wavevectors = 2
      params%num_states = 2
      params%num_nl_states = 1

      params%num_plane_waves = 2 * params%num_wavevectors + 1
      params%total_grid_size = params%num_plane_waves*params%num_plane_waves*params%num_plane_waves
    end subroutine

    ! Populate params from ordered command line arguments:
    !   dftoy [num_wavevectors [num_states [num_nl_states]]]
    ! Any argument not given keeps its value from set_default_config().
    subroutine get_config()
      call set_default_config()

      if (command_argument_count() >= 1) call read_int_arg(1, "num_wavevectors", params%num_wavevectors)
      if (command_argument_count() >= 2) call read_int_arg(2, "num_states", params%num_states)
      if (command_argument_count() >= 3) call read_int_arg(3, "num_nl_states", params%num_nl_states)
      !setting the iteration count will disable convergence exiting solver early
      if (command_argument_count() >= 4) then 
        call read_int_arg(4, "iteration count", params%max_iter)
        params%allow_convergence = .false.
      end if 

      ! Recompute fields derived from the (possibly overridden) inputs
      params%num_plane_waves = 2 * params%num_wavevectors + 1
      params%total_grid_size = params%num_plane_waves*params%num_plane_waves*params%num_plane_waves
    end subroutine

    subroutine read_int_arg(pos, name, val)
      integer, intent(in) :: pos
      character(len=*), intent(in) :: name
      integer, intent(inout) :: val

      character(len=256) :: arg
      integer :: stat

      call get_command_argument(pos, arg)
      read(arg, *, iostat=stat) val
      if (stat /= 0) then
        call dftoy_print("Invalid value for " // name // ": '" // trim(arg) // "' (expected an integer)")
        call usage()
        error stop 1
      end if
    end subroutine

    subroutine print_version()
      call dftoy_print("DFToy version TODO")
    end subroutine

    subroutine usage()
      call dftoy_print("TODO usages")
    end subroutine

    subroutine dftoy_print(msg)
      character(len=*) :: msg

      print *, msg
    end subroutine
end module
