CLASS zcl_fi_bp_block_helper DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun .

    CLASS-METHODS block_customer_sa
      IMPORTING
        iv_customer TYPE zfi_cus_appr-customer
        iv_salesorg TYPE zfi_cus_appr-sales_org
        iv_distr    TYPE zfi_cus_appr-distr_chan
        iv_div      TYPE zfi_cus_appr-division.

    CLASS-METHODS unblock_customer_sa
      IMPORTING
        iv_customer TYPE zfi_cus_appr-customer
        iv_salesorg TYPE zfi_cus_appr-sales_org
        iv_distr    TYPE zfi_cus_appr-distr_chan
        iv_div      TYPE zfi_cus_appr-division.

  PROTECTED SECTION.
  PRIVATE SECTION.

    CLASS-METHODS change_block_status
      IMPORTING
        iv_customer TYPE zfi_cus_appr-customer
        iv_salesorg TYPE zfi_cus_appr-sales_org
        iv_distr    TYPE zfi_cus_appr-distr_chan
        iv_div      TYPE zfi_cus_appr-division
        iv_billblk  TYPE char2
        iv_delblk   TYPE char2
        iv_ordblk   TYPE char2
        iv_block    TYPE abap_bool.

ENDCLASS.



CLASS ZCL_FI_BP_BLOCK_HELPER IMPLEMENTATION.


  METHOD block_customer_sa.

    " set the block
    change_block_status(
      iv_customer = iv_customer
      iv_salesorg = iv_salesorg
      iv_distr    = iv_distr
      iv_div      = iv_div
      iv_block    = 'X'
      iv_billblk  = 'Y2'   " BillingIsBlockedForCustomer
      iv_delblk   = '02'   " DeliveryIsBlockedForCustomer
      iv_ordblk   = 'Y1'   " OrderIsBlockedForCustomer
    ).

  ENDMETHOD.


  METHOD unblock_customer_sa.

    " Unblock = clear the fields
    change_block_status(
      iv_customer = iv_customer
      iv_salesorg = iv_salesorg
      iv_distr    = iv_distr
      iv_div      = iv_div
      iv_block    = ''
      iv_billblk  = ''
      iv_delblk   = ''
      iv_ordblk   = ''
    ).

  ENDMETHOD.


  METHOD change_block_status.

    DATA(lv_customer) = iv_customer.
    SHIFT lv_customer LEFT DELETING LEADING '0'.

    DATA(lv_url) = cl_abap_context_info=>get_system_url( ).

    DATA(lv_base_url) = SWITCH #( lv_url
                             WHEN 'my426735.s4hana.cloud.sap' THEN `https://my426735-api.s4hana.cloud.sap`
                             WHEN 'my428828.s4hana.cloud.sap' THEN `https://my428828-api.s4hana.cloud.sap`
                             WHEN 'my431230.s4hana.cloud.sap' THEN `https://my431230-api.s4hana.cloud.sap` ).


    DATA(lv_path) = |/sap/opu/odata/sap/API_BUSINESS_PARTNER/|
                  && |A_CustomerSalesArea(Customer='{ lv_customer }',|
                  && |SalesOrganization='{ iv_salesorg }',|
                  && |DistributionChannel='{ iv_distr }',|
                  && |Division='{ iv_div }')|.

    " Create HTTP Destination using URL
    DATA(lo_dest) = cl_http_destination_provider=>create_by_url(
                       i_url = lv_base_url ).

    " Create HTTP Client
    DATA(lo_client) = cl_web_http_client_manager=>create_by_http_destination( lo_dest ).

    " Fetch CSRF Token
    DATA(lo_req) = lo_client->get_http_request( ).

    " Set HTTP method using SET_HEADER_FIELD for method
    lo_req->set_header_field( i_name = '~request_method' i_value = 'GET' ).
    lo_req->set_header_field( i_name = 'x-csrf-token' i_value = 'fetch' ).
    lo_req->set_uri_path( lv_path ).

    " Add Basic Authentication (Communication User)
    lo_req->set_authorization_basic(
        i_username = 'ZZZZABAP'
        i_password = '>5BtF<Y&naf%9@e#{$38raT{aYH8]km8]G3)WwUL' ).

    DATA(lo_resp) = lo_client->execute( if_web_http_client=>get ).
    DATA(lv_csrf) = lo_resp->get_header_field( 'x-csrf-token' ).
    DATA(lv_cookie) = lo_resp->get_header_field( 'set-cookie' ).

    "-----------------------------------------------------------
    " Prepare JSON body
    "-----------------------------------------------------------
    DATA lv_body TYPE string.

    IF iv_block = abap_true. "BLOCK CUSTOMER
      lv_body =
        |\{\n| &&
        |  "d": \{\n| &&
        |    "BillingIsBlockedForCustomer": "Y2",\n| &&
        |    "DeliveryIsBlockedForCustomer": "02",\n| &&
        |    "OrderIsBlockedForCustomer": "Y1"\n| &&
        |  \}\n| &&
        |\}|.
    ELSE.                 "UNBLOCK CUSTOMER
      lv_body =
        |\{\n| &&
        |  "d": \{\n| &&
        |    "BillingIsBlockedForCustomer": "",\n| &&
        |    "DeliveryIsBlockedForCustomer": "",\n| &&
        |    "OrderIsBlockedForCustomer": ""\n| &&
        |  \}\n| &&
        |\}|.
    ENDIF.

    " PATCH Call
    lo_req = lo_client->get_http_request( ).

    " Set HTTP method using SET_HEADER_FIELD for method
    lo_req->set_header_field( i_name = '~request_method' i_value = 'PATCH' ).
    lo_req->set_uri_path( lv_path ).
    lo_req->set_header_field( i_name = 'Content-Type' i_value = 'application/json' ).
    lo_req->set_header_field( i_name = 'x-csrf-token' i_value = lv_csrf ).

    " Add Basic Authentication again for PATCH call
    lo_req->set_authorization_basic(
        i_username = 'ZZZZABAP'
        i_password = '>5BtF<Y&naf%9@e#{$38raT{aYH8]km8]G3)WwUL' ).

    IF lv_cookie IS NOT INITIAL.
      lo_req->set_header_field( i_name = 'cookie' i_value = lv_cookie ).
    ENDIF.

    lo_req->set_text( lv_body ).

    lo_resp = lo_client->execute( if_web_http_client=>patch ).

    DATA(ls_status) = lo_resp->get_status( ).

    " Error Handling
    IF lo_resp->get_status( )-code >= 300.
      DATA(lv_err) = lo_resp->get_text( ).
      " Handle error
    ELSE.
      " Success
    ENDIF.

  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.

    " Unblock = clear the fields
    change_block_status(
      iv_customer = '1000017'
      iv_salesorg = '2100'
      iv_distr    = '00'
      iv_div      = '00'
      iv_block    = ''
      iv_billblk  = ''
      iv_delblk   = ''
      iv_ordblk   = ''
    ).

  ENDMETHOD.
ENDCLASS.
