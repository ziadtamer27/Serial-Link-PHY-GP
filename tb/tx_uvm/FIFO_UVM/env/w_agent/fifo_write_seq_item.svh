class fifo_write_seq_item extends uvm_sequence_item;
`uvm_object_utils(fifo_write_seq_item)

    function new(string name = "fifo_write_seq_item");
        super.new(name);
    endfunction

endclass //fifo_write_seq_item extends superClass