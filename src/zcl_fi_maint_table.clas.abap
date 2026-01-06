CLASS zcl_fi_maint_table DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun .
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_FI_MAINT_TABLE IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.

    DATA: lt_cus_rules TYPE TABLE OF zfi_cus_wfrules,
          lt_cus_apr   TYPE TABLE OF zfi_cus_appr.

*    DELETE FROM zfi_cus_rules.
*    DELETE FROM zfi_cus_appr.

*    DATA(lv_url) = cl_abap_context_info=>get_system_url( ).
*
*    lt_cus_rules = VALUE #(
*                     ( comp_code = '2000' level_no = 1 sales_office = '' approver = 'CB9980000060'  email = 'shadab.hussain@techorbitgroup.com' active = 'X'  ) ).
*
*    INSERT zfi_cus_wfrules FROM TABLE @lt_cus_rules.
*
*    IF sy-subrc = 0.
*      COMMIT WORK.
*    ENDIF.
*    lt_cus_apr = VALUE #( (   uuid = '1234567890123456'
*                              customer = '1000017'
*                              customer_name = 'TATA Steels Ltd'
*                              region = 'Pune'
*                              city = 'Pune'
*                              state = 'Maharastra'
*                              postal_code = '831001'
*                              sales_org  = '2100'
*                              distr_chan = '00'
*                              division = '00'
*                              comp_code = '2000'
*                              change_type = 'CHANGE'
*                              status = 'Pending'
*                              current_level = 1
*                              max_level = 2
*                              current_approver = 'CB9980000060'
*                              requested_by = 'CB9980000060'
*                               ) ).

    update zfi_cus_appr
     set sales_office = '101'
     WHERE uuid = '42010A0B908C1FE0B1C083AF17A2E00D'.

    IF sy-subrc = 0.
      COMMIT WORK.
    ENDIF.

    out->write( 'Approval data is inserted' ).


  ENDMETHOD.
ENDCLASS.
