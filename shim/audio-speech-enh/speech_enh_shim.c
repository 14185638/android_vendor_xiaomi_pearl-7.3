/*
 * Compatibility shim for Aristotle's split speech-enhancement libraries.
 *
 * The Aristotle Aurisys HAL loads the library configured as "mtk_speech_enh"
 * (/vendor/lib64/lib_speech_enh.so) and looks up the C symbol
 * mtk_arsi_parsing_param_file_by_custom_info in it. Aristotle does not ship
 * lib_speech_enh.so: the actual parser lives in libmtkspparser.so and exports
 * this function with C++ linkage, while the processing entry points live in
 * libMtkSpeechEnh.so. Export the expected C symbol and forward it to the
 * C++ parser.
 */

typedef void (*arsi_log_fn)(const char *, ...);

extern int mtk_arsi_parsing_param_file_by_custom_info_cpp(
    const void *task_config, const void *lib_config,
    const void *string_buf1, const void *string_buf2,
    const void *string_buf3, void *data_buf, arsi_log_fn log)
    __asm__("_Z42mtk_arsi_parsing_param_file_by_custom_infoPK18arsi_task_config_tPK17arsi_lib_config_tPK12string_buf_tS7_S7_P10data_buf_tPFvPKczE");

__attribute__((visibility("default")))
int mtk_arsi_parsing_param_file_by_custom_info(
    const void *task_config, const void *lib_config,
    const void *string_buf1, const void *string_buf2,
    const void *string_buf3, void *data_buf, arsi_log_fn log)
{
    return mtk_arsi_parsing_param_file_by_custom_info_cpp(
        task_config, lib_config, string_buf1, string_buf2, string_buf3,
        data_buf, log);
}
