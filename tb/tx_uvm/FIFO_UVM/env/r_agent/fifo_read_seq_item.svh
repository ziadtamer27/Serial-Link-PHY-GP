class fifo_read_seq_item extends uvm_sequence_item;
`uvm_object_utils(fifo_read_seq_item)
    function new(string name = "fifo_read_seq_item");
    super.new(name);
    endfunction 


endclass //fifo_read_seq_item extends uvm_seq_item