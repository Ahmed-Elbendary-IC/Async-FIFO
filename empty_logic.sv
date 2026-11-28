module check_empty #(
    parameter width_ptr = 5
)(
    input  logic [width_ptr - 1 : 0] rgray_next,
    input  logic [width_ptr - 1 : 0] wgray_rsync,
    output logic rempty
);

assign rempty = (rgray_next == wgray_rsync);

endmodule
