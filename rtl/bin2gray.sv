module bin2gray #(parameter width = 4)(

    input  logic [width -1 : 0] bin,
    output logic [width -1 : 0] gray
);

    assign gray = bin ^(bin >> 1);

endmodule
