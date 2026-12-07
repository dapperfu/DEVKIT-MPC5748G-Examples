/* Linker script for one MPC5748G core, or for the SingleElf image.
 * Preprocess with clang -E -P. lld consumes the result.
 *
 * LAYOUT_FLASH  code in flash, data loaded from flash into SRAM
 * LAYOUT_RAM    code and data in this core's SRAM, no reset header
 * SINGLEELF     three stacks in the boot core's SRAM window
 */
ENTRY(_start)

__HEAP_SIZE = 0;
__STACK_SIZE = 4096;
SRAM_SIZE = 256K;
SRAM_BASE_ADDR = SRAM_BASE;

MEMORY
{
#if LAYOUT_FLASH
    flash_rchw : org = 0x00FA0000, len = 0x4
    cpu0_reset_vec : org = 0x00FA0010, len = 0x4
    cpu1_reset_vec : org = 0x00FA0014, len = 0x4
    cpu2_reset_vec : org = 0x00FA0004, len = 0x4
    m_text : org = FLASH_ORG, len = 1856K
    m_data : org = SRAM_BASE, len = 256K
#else
    m_text : org = SRAM_BASE, len = 256K
#endif
}

SECTIONS
{
#if LAYOUT_FLASH
    .rchw :
    {
        KEEP(*(.rchw))
    } > flash_rchw

    .cpu0_reset_vector :
    {
        KEEP(*(.cpu0_reset_vector))
    } > cpu0_reset_vec

    .cpu1_reset_vector :
    {
        KEEP(*(.cpu1_reset_vector))
    } > cpu1_reset_vec

    .cpu2_reset_vector :
    {
        KEEP(*(.cpu2_reset_vector))
    } > cpu2_reset_vec
#endif

    .startup : ALIGN(0x400)
    {
        __start = .;
        *(.startup)
    } > m_text

    .core_exceptions_table : ALIGN(4096)
    {
        __IVPR_VALUE = .;
        *(.core_exceptions_table)
    } > m_text

    .intc_vector_table : ALIGN(4096)
    {
        *(.intc_vector_table)
    } > m_text

    .text :
    {
        *(.text.startup)
        *(.text)
        *(.text.*)
        KEEP(*(.init))
        KEEP(*(.fini))
        . = ALIGN(16);
    } > m_text

    .rodata :
    {
        *(.rodata)
        *(.rodata.*)
    } > m_text

    .eh_frame_hdr : { *(.eh_frame_hdr) } > m_text
    .eh_frame : { KEEP(*(.eh_frame)) } > m_text

#if LAYOUT_FLASH
    .data :
    {
        *(.data)
        *(.data.*)
    } > m_data AT> m_text

    .sdata2 :
    {
        *(.sdata2)
        *(.sdata2.*)
    } > m_data AT> m_text

    .sdata :
    {
        *(.sdata)
        *(.sdata.*)
    } > m_data AT> m_text

    .sbss2 (NOLOAD) :
    {
        *(.sbss2)
        *(.sbss2.*)
    } > m_data

    .bss (NOLOAD) :
    {
        __BSS_START = .;
        *(.sbss)
        *(.sbss.*)
        *(.bss)
        *(.bss.*)
        *(COMMON)
        __BSS_END = .;
    } > m_data

    .stack (NOLOAD) : ALIGN(16)
    {
        __HEAP = .;
        PROVIDE(_end = .);
        PROVIDE(end = .);
        . += __HEAP_SIZE;
        __HEAP_END = .;
        _stack_end = .;
#else
    .data :
    {
        *(.data)
        *(.data.*)
    } > m_text

    .sdata2 :
    {
        *(.sdata2)
        *(.sdata2.*)
    } > m_text

    .sdata :
    {
        *(.sdata)
        *(.sdata.*)
    } > m_text

    .sbss2 (NOLOAD) :
    {
        *(.sbss2)
        *(.sbss2.*)
    } > m_text

    .bss (NOLOAD) :
    {
        __BSS_START = .;
        *(.sbss)
        *(.sbss.*)
        *(.bss)
        *(.bss.*)
        *(COMMON)
        __BSS_END = .;
    } > m_text

    .stack (NOLOAD) : ALIGN(16)
    {
        __HEAP = .;
        PROVIDE(_end = .);
        PROVIDE(end = .);
        . += __HEAP_SIZE;
        __HEAP_END = .;
        _stack_end = .;
#endif
#if SINGLEELF
        . += __STACK_SIZE;
        __SP_INIT0 = .;
        . += 4;
        . += __STACK_SIZE;
        __SP_INIT1 = .;
        . += 4;
        . += __STACK_SIZE;
        __SP_INIT2 = .;
        . += 4;
#else
        . += __STACK_SIZE;
        __SP_INIT = .;
        . += 4;
#endif
    } > 
#if LAYOUT_FLASH
    m_data
#else
    m_text
#endif

    __DATA_SRAM_ADDR = ADDR(.data);
    __SDATA_SRAM_ADDR = ADDR(.sdata);
    __DATA_SIZE = SIZEOF(.data);
    __SDATA_SIZE = SIZEOF(.sdata);
    __DATA_ROM_ADDR = LOADADDR(.data);
    __SDATA_ROM_ADDR = LOADADDR(.sdata);
    __SRAM_SIZE = SRAM_SIZE;
    __SRAM_BASE_ADDR = SRAM_BASE_ADDR;
    __BSS_SIZE = __BSS_END - __BSS_START;
    _SDA_BASE_ = ADDR(.sdata) + 0x8000;
    _SDA2_BASE_ = ADDR(.sdata2) + 0x8000;
}
