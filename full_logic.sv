module check_full #(
    parameter width_ptr = 5
)(
    input  logic [width_ptr - 1 : 0] wgray_next,
    input  logic [width_ptr - 1 : 0] rgray_wsync,
    output logic                     wfull
);

assign wfull = (wgray_next == {~rgray_wsync[width_ptr - 1 : width_ptr - 2], rgray_wsync[width_ptr -3 : 0]});

endmodule
