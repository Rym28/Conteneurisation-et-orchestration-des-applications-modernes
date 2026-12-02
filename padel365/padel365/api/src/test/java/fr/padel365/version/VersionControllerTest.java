package fr.padel365.version;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.boot.info.BuildProperties;

import java.util.Properties;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class VersionControllerTest {

    @Test
    @SuppressWarnings("unchecked")
    void expose_version_et_commit() {
        Properties props = new Properties();
        props.setProperty("version", "1.4.0");
        ObjectProvider<BuildProperties> provider = mock(ObjectProvider.class);
        when(provider.getIfAvailable()).thenReturn(new BuildProperties(props));

        VersionController.Version v = new VersionController(provider, "3f9c2a1b").version();

        assertThat(v.application()).isEqualTo("padel365-api");
        assertThat(v.version()).isEqualTo("1.4.0");
        assertThat(v.commit()).isEqualTo("3f9c2a1b");
    }

    @Test
    @SuppressWarnings("unchecked")
    void version_dev_sans_build_info() {
        ObjectProvider<BuildProperties> provider = mock(ObjectProvider.class);
        assertThat(new VersionController(provider, "inconnu").version().version()).isEqualTo("dev");
    }
}
