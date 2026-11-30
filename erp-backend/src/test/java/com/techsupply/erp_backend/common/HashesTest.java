package com.techsupply.erp_backend.common;

import com.techsupply.erp_backend.common.domain.Hashes;
import org.junit.jupiter.api.Test;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class HashesTest {
    @Test void calculaSha256HexadecimalConocidoEnUtf8() {
        assertThat(Hashes.sha256Hex("abc"))
            .isEqualTo("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
        assertThat(Hashes.sha256Hex("ñ")).hasSize(64).isNotEqualTo(Hashes.sha256Hex("n"));
    }

    @Test void esDeterministaYRechazaNulo() {
        assertThat(Hashes.sha256Hex("1|2|3")).isEqualTo(Hashes.sha256Hex("1|2|3"));
        assertThatThrownBy(() -> Hashes.sha256Hex(null)).isInstanceOf(NullPointerException.class);
    }
}
