CLASS zcl_fi_schedule_job DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    " For interactive testing in ADT (F9)
    INTERFACES if_oo_adt_classrun.

    " For Application Job definition & scheduling
    INTERFACES if_apj_dt_exec_object.
    INTERFACES if_apj_rt_exec_object.

  PROTECTED SECTION.
  PRIVATE SECTION.


ENDCLASS.



CLASS ZCL_FI_SCHEDULE_JOB IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.

    NEW zcl_fi_cusappr_polling( )->poll( ).
    out->write( |Polling job wrapper executed.| ).

  ENDMETHOD.


  METHOD if_apj_rt_exec_object~execute.
    NEW zcl_fi_cusappr_polling( )->poll( ).
  ENDMETHOD.


  METHOD if_apj_dt_exec_object~get_parameters.

  ENDMETHOD.
ENDCLASS.
