---
Title: Custom classifier Java class for Guardium
Description: This guide describes how to create a custom classifier Java class for Guardium
Date: 2023-04-14
Author: Richard Lennert
Modified: 2023-04-14
Product: IBM Security Guardium 11.4, IBM JDK 8.0.7.0
Template: index
---
# Custom classifier Java class for Guardium

This approach was tested with IBM Security Guardium 11.4 and IBM JDK 8.0.7.0.

First, create a local copy of the `Evaluation` interface that your class must implement.

```java
package com.guardium.classifier.custom;

import java.io.Serializable;

public interface Evaluation extends Serializable {
	public boolean evaluate(String value);
}
```

Then, develop your logic in a class that implements this interface.

```java
package com.guardium.classifier.custom;

public class MyClassifier implements Evaluation {

	private static final long serialVersionUID = -1962187816746123717L;

	public MyClassifier() {
		
	}

	@Override
	public boolean evaluate(String value) {
		// Implement your logic here
		return false;
	}
}
```

As your scenario is executed Guardium will instantiate your class once, then call `evaluate()` for each value that needs to be classified. This function must return a boolean value, `true` if the value meets the conditions of the classifier, `false` otherwise.

Compile your class with the latest release of IBM JDK version 8, for example:

```bash
<ibm_jdk_path>/bin/javac Evaluation.java MyClassifier.java
```

Next, upload the compiled `MyClassifier.class` as described in the following article: https://www.ibm.com/docs/en/guardium/11.4?topic=system-manage-custom-classes

The class can be used in a classification rule by setting its fully qualified class name in the `Evaluation name` field of the rule. (Details: https://www.ibm.com/docs/en/guardium/11.4?topic=discover-rule-criteria)

